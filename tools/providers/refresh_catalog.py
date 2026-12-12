"""Rebuild AzeRPG's bundled catalog of free inference providers and models (#443, epic #449).

Downloads data/providers.json and data/models.json from Awesome Free AI APIs
(https://github.com/RitOnchain/awesome-free-ai-apis, data licensed CC BY 4.0), keeps only what
the app can use, and writes one deterministic JSON file with the attribution and a note that it
was changed.

A provider is kept when it:

  - serves the OpenAI chat API (openai_compatible) at an https base_url;
  - has at least one free chat model with a model ID;
  - is not flagged not-chat or base-url-unconfirmed.

Other flags (logs-prompts, limited-time, models-unconfirmed, ...) are passed through for players
to see. Anthropic-API URLs, embeddings, image, speech and other non-chat models are left out, as
are the source's local runtimes (local-ollama, ...), which are custom providers (#447). The IDs
anthropic, openai and xai are reserved for the app's built-in paid providers (#508, ADR-015) and
are never taken from the source.

The downloads are untrusted data: they are only parsed as JSON, every field is type-checked,
strings are cleaned of control characters and capped in length, and URLs must be https with a
host and no user info. An entry that fails a check is skipped with a warning.

Usage, from the repository root:

  python tools/providers/refresh_catalog.py --out client/assets/providers/free-providers.json

Options:

  --ref REF       the source git ref (default main); the data is read at its commit
  --cache DIR     keep the raw downloads in DIR
  --offline       rebuild from --cache without the network

Providers are sorted by ID and models by ID, and keys are sorted, so a refresh makes small diffs.
Running it again on the same source commit gives a byte-identical file. Python 3 standard
library only. CREDITS.md says what is bundled.
"""

import argparse
import json
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

REPO = "RitOnchain/awesome-free-ai-apis"
COMMIT_API = "https://api.github.com/repos/" + REPO + "/commits/{ref}"
RAW = "https://raw.githubusercontent.com/" + REPO + "/{sha}/data/{name}"
USER_AGENT = "azerpg-provider-catalog"
FORMAT = 1
MAX_DOWNLOAD = 4 * 1024 * 1024

SOURCE = {
    "name": "Awesome Free AI APIs",
    "author": "RitOnchain",
    "url": "https://github.com/" + REPO,
    "license": "CC BY 4.0",
    "license_url": "https://creativecommons.org/licenses/by/4.0/",
    "attribution": "Awesome Free AI APIs by @RitOnchain, CC BY 4.0",
    "changes": (
        "Modified by AzeRPG: only OpenAI-compatible providers with an https base URL and at "
        "least one free chat model are kept, with a subset of their fields; providers flagged "
        "not-chat or base-url-unconfirmed, non-chat models and local runtimes are removed; "
        "whitespace is tidied and long text is shortened."
    ),
}

TIERS = {"permanent", "renewable", "trial"}
EXCLUDED_FLAGS = {"not-chat", "base-url-unconfirmed"}
# The app's built-in paid providers (#508, ADR-015): their IDs never come from the catalog.
RESERVED_IDS = {"anthropic", "openai", "xai"}
PROVIDER_ID = re.compile(r"[a-z0-9][a-z0-9-]{0,63}")
FLAG = re.compile(r"[a-z0-9][a-z0-9-]{0,39}")
DATE = re.compile(r"\d{4}-\d{2}-\d{2}")
SHA = re.compile(r"[0-9a-f]{40}")
# A model ID is sent as the request's `model`: printable ASCII, no spaces.
MODEL_ID = re.compile(r"[\x21-\x7e]{1,128}")
PLACEHOLDER = re.compile(r"\{([a-z][a-z0-9_]{0,31})\}")
HOST = re.compile(r"[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+")
CONTROL = re.compile(r"[\x00-\x1f\x7f-\x9f​-‏ -‮⁦-⁩﻿]+")

# Length caps per text field, in characters.
CAPS = {
    "name": 80,
    "free_offer": 300,
    "rate_limit": 300,
    "quota": 300,
    "signup": 120,
    "extra_setup": 200,
    "notes": 1200,
    "model_name": 128,
}


class CatalogError(Exception):
    pass


def warn(message):
    print(f"refresh_catalog: warning: {message}", file=sys.stderr)


class Source:
    """Fetches JSON, optionally through a cache folder, optionally offline."""

    def __init__(self, cache, offline):
        self.cache = Path(cache) if cache else None
        self.offline = offline
        if offline and not self.cache:
            raise CatalogError("--offline needs --cache")
        if self.cache:
            self.cache.mkdir(parents=True, exist_ok=True)

    def _cache_file(self, url):
        name = re.sub(r"[^A-Za-z0-9._-]+", "_", url.split("://", 1)[-1])
        return self.cache / (name[:180] + ".json")

    def get(self, url, accept="application/json"):
        cached = self._cache_file(url) if self.cache else None
        if cached and cached.exists():
            return json.loads(cached.read_text(encoding="utf-8"))
        if self.offline:
            raise CatalogError(f"not in the cache: {url}")
        request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": accept})
        with urllib.request.urlopen(request, timeout=60) as response:
            body = response.read(MAX_DOWNLOAD + 1)
        if len(body) > MAX_DOWNLOAD:
            raise CatalogError(f"{url} is larger than {MAX_DOWNLOAD} bytes")
        text = body.decode("utf-8")
        data = json.loads(text)
        if cached:
            cached.write_text(text, encoding="utf-8")
        return data


def text(value, cap, where):
    """A cleaned, capped string; "" for a missing value. Not a string: an error."""
    if value is None:
        return ""
    if not isinstance(value, str):
        raise CatalogError(f"{where}: expected text, got {type(value).__name__}")
    value = " ".join(CONTROL.sub(" ", value).split())
    if len(value) > cap:
        value = value[: cap - 1].rstrip() + "…"
    return value


def flag(value, where):
    if not isinstance(value, bool):
        raise CatalogError(f"{where}: expected true or false")
    return value


def https_url(value, where, placeholders=False):
    """An https URL with a host and no user info, query or fragment; None for ""."""
    value = text(value, 300, where)
    if not value or value.lower() == "none":
        return None
    template = PLACEHOLDER.sub("x", value) if placeholders else value
    if "{" in template or "}" in template or " " in template:
        raise CatalogError(f"{where}: bad URL {value!r}")
    parts = urllib.parse.urlsplit(template)
    if parts.scheme != "https" or not parts.hostname or not HOST.fullmatch(parts.hostname):
        raise CatalogError(f"{where}: not an https URL: {value!r}")
    if parts.username or parts.password or parts.port or parts.netloc != parts.hostname:
        raise CatalogError(f"{where}: unexpected user, password or port: {value!r}")
    if placeholders and (parts.query or parts.fragment):
        raise CatalogError(f"{where}: a base URL takes no query or fragment: {value!r}")
    if placeholders and PLACEHOLDER.search(urllib.parse.urlsplit(value).netloc):
        raise CatalogError(f"{where}: a placeholder must be in the path: {value!r}")
    return value


def convert_model(raw, where):
    if not isinstance(raw, dict):
        raise CatalogError(f"{where}: expected an object")
    model_id = raw.get("id")
    if not isinstance(model_id, str) or not MODEL_ID.fullmatch(model_id):
        raise CatalogError(f"{where}: no usable model ID ({model_id!r})")
    context = raw.get("context")
    if context is not None and (isinstance(context, bool) or not isinstance(context, int) or context <= 0):
        raise CatalogError(f"{where}: bad context length {context!r}")
    return {
        "id": model_id,
        "name": text(raw.get("name"), CAPS["model_name"], where) or model_id,
        "context": context,
        "vision": flag(raw.get("vision", False), where),
    }


def convert_provider(raw, models):
    where = f"provider {raw.get('id')!r}"
    provider_id = raw.get("id")
    if not isinstance(provider_id, str) or not PROVIDER_ID.fullmatch(provider_id):
        raise CatalogError(f"{where}: bad ID")
    if provider_id.startswith("custom-"):
        # The app keeps custom- IDs for the player's own providers (#447).
        raise CatalogError(f"{where}: custom- IDs are reserved")
    if provider_id in RESERVED_IDS:
        # Built-in paid providers (#508); the app describes them itself.
        raise CatalogError(f"{where}: {provider_id} is a built-in paid provider")
    tier = raw.get("tier")
    if tier not in TIERS:
        raise CatalogError(f"{where}: unknown tier {tier!r}")
    flags = raw.get("flags") or []
    if not isinstance(flags, list) or not all(isinstance(f, str) and FLAG.fullmatch(f) for f in flags):
        raise CatalogError(f"{where}: bad flags {flags!r}")
    verified = raw.get("verified")
    if not isinstance(verified, str) or not DATE.fullmatch(verified):
        raise CatalogError(f"{where}: bad verified date {verified!r}")
    base_url = https_url(raw.get("base_url"), where + " base_url", placeholders=True)
    if not base_url:
        raise CatalogError(f"{where}: no base URL")
    name = text(raw.get("name"), CAPS["name"], where)
    if not name:
        raise CatalogError(f"{where}: no name")
    return {
        "id": provider_id,
        "name": name,
        "tier": tier,
        "website": https_url(raw.get("website"), where + " website"),
        "key_url": https_url(raw.get("key_url"), where + " key_url"),
        "base_url": base_url.rstrip("/"),
        "extra_setup": text(raw.get("extra_setup"), CAPS["extra_setup"], where),
        "free_offer": text(raw.get("free_offer"), CAPS["free_offer"], where),
        "rate_limit": text(raw.get("rate_limit"), CAPS["rate_limit"], where),
        "quota": text(raw.get("quota"), CAPS["quota"], where),
        "signup": text(raw.get("signup"), CAPS["signup"], where),
        "card": flag(raw.get("card", False), where),
        "phone": flag(raw.get("phone", False), where),
        "notes": text(raw.get("notes"), CAPS["notes"], where),
        "verified": verified,
        "flags": sorted(set(flags)),
        "models": models,
    }


def build(source, ref):
    if not re.fullmatch(r"[A-Za-z0-9._/-]{1,100}", ref):
        raise CatalogError(f"bad ref {ref!r}")
    commit = source.get(COMMIT_API.format(ref=ref), accept="application/vnd.github+json")
    sha = commit.get("sha") if isinstance(commit, dict) else None
    if not isinstance(sha, str) or not SHA.fullmatch(sha):
        raise CatalogError(f"no commit for ref {ref!r}")
    raw_providers = source.get(RAW.format(sha=sha, name="providers.json"))
    raw_models = source.get(RAW.format(sha=sha, name="models.json"))
    if not isinstance(raw_providers, list) or not isinstance(raw_models, list):
        raise CatalogError("providers.json and models.json must each be a list")

    # Free chat models per provider, deduplicated by ID.
    chat = {}
    for index, raw in enumerate(raw_models):
        if not isinstance(raw, dict) or raw.get("type") != "chat":
            continue
        where = f"model {index} ({raw.get('provider')!r} {raw.get('name')!r})"
        try:
            model = convert_model(raw, where)
        except CatalogError as error:
            warn(f"skipped {error}")
            continue
        models = chat.setdefault(raw.get("provider"), {})
        if model["id"] in models:
            warn(f"skipped {where}: duplicate ID {model['id']!r}")
            continue
        models[model["id"]] = model

    providers = []
    seen = set()
    for raw in raw_providers:
        if not isinstance(raw, dict):
            warn("skipped a provider that is not an object")
            continue
        provider_id = raw.get("id")
        flags = raw.get("flags") or []
        if raw.get("openai_compatible") is not True or not raw.get("base_url"):
            continue
        if isinstance(flags, list) and EXCLUDED_FLAGS.intersection(f for f in flags if isinstance(f, str)):
            continue
        models = sorted(chat.get(provider_id, {}).values(), key=lambda m: m["id"])
        if not models:
            continue
        try:
            provider = convert_provider(raw, models)
        except CatalogError as error:
            warn(f"skipped {error}")
            continue
        if provider["id"] in seen:
            warn(f"skipped duplicate provider {provider['id']!r}")
            continue
        seen.add(provider["id"])
        providers.append(provider)

    if not providers:
        raise CatalogError("no provider was kept")
    providers.sort(key=lambda p: p["id"])
    kept_models = sum(len(p["models"]) for p in providers)
    print(
        f"Kept {len(providers)} of {len(raw_providers)} providers and {kept_models} of "
        f"{len(raw_models)} models ({sum(len(m) for m in chat.values())} usable chat models).",
    )
    return {
        "format": FORMAT,
        "source": {**SOURCE, "commit": sha},
        "verified": max(p["verified"] for p in providers),
        "providers": providers,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--out", required=True, help="the JSON file to write")
    parser.add_argument("--ref", default="main", help="the source git ref")
    parser.add_argument("--cache", help="folder for the raw downloads")
    parser.add_argument("--offline", action="store_true", help="rebuild from --cache only")
    args = parser.parse_args()
    try:
        data = build(Source(args.cache, args.offline), args.ref)
    except (CatalogError, OSError, ValueError) as error:
        print(f"refresh_catalog: {error}", file=sys.stderr)
        return 1
    text_out = json.dumps(data, sort_keys=True, indent=1, ensure_ascii=False) + "\n"
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(text_out, encoding="utf-8", newline="\n")
    print(f"Wrote {out} ({len(text_out.encode('utf-8'))} bytes).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
