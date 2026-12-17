"""Offline checks of the research code (no network): python selftest.py"""

import attribution as A

ids = {"mara", "ren"}


def test_loader_and_fixture():
    scenes = {s.id: s for s in A.load_scenes()}
    s01 = scenes["s01"]
    assert s01.expected == ["mara", "ren", "narrator"]
    assert A.match_lines(s01.text, A.load_cast(), s01.cast) == ["mara", "ren", "narrator"]
    # the issue's trap: the last quote must not go to Ren because his name is nearby
    assert A.naive_nearest(s01.text, A.load_cast(), s01.cast)[2] == "ren"
    assert len(scenes) >= 20
    assert scenes["s09"].expected == []  # no dialogue


def test_tag_parser_cases():
    ok = A.parse_tags('Rain. {{mara}}"Stay," Mara said. {{?}}"Too late."', ids)
    assert ok.predicted == ["mara", "narrator"] and ok.omitted == 0 and ok.clean == 'Rain. "Stay," Mara said. "Too late."'
    omitted = A.parse_tags('{{mara}}"A," she said. "B."', ids)
    assert omitted.predicted == ["mara", "narrator"] and omitted.omitted == 1
    unknown = A.parse_tags('{{zed}}"A."', ids)
    assert unknown.predicted == ["narrator"] and unknown.unknown_ids == ["zed"]
    bad = A.parse_tags('{mara}"A." {{ren"B."', ids)
    assert bad.malformed == 2 and bad.omitted == 2
    star = A.parse_tags('{{mara}}**"Run!"** she cried.', ids)
    assert star.predicted == ["mara"]


def test_integrity():
    assert A.integrity("a b c", "a  b c")["ok"]
    r = A.integrity("a b c d", "a b d")
    assert not r["ok"] and r["dropped"] == 1 and r["added"] == 0
    r = A.integrity("a b", "a b b")
    assert r["added"] == 1


def test_score_keeps_wrong_apart_from_fallback():
    c = A.score(["mara", "ren", "narrator", "narrator"], ["mara", "narrator", "narrator", "ren"])
    assert (c.correct, c.unresolved, c.fallback_ok, c.wrong) == (1, 1, 1, 1)


def test_quotes_nested_and_curly():
    t = "\"Brann said, 'go,' and I went,\" Ren said. “Ok,” Mara said."
    assert len(A.extract_quotes(t)) == 2


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
            print("ok", name)
