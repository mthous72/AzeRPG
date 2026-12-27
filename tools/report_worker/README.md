# The report Worker

Receives the reports players send about AI replies (#656) and keeps them in a database on your own
Cloudflare account, for 90 days. Why it is built this way:
[ADR-027](../../docs/decisions/ADR-027-reports-of-ai-replies.md).

## Set it up (once)

You need a free [Cloudflare account](https://dash.cloudflare.com/sign-up) and
[Node.js](https://nodejs.org) 22 or later. No domain and no payment card.

In this folder:

1. `npx wrangler login` and allow it in the browser.
2. `npx wrangler d1 create azerpg-reports`. Copy the `database_id` it prints into `wrangler.toml`. If
   it offers to edit the file for you, answer no.
3. `npx wrangler d1 execute azerpg-reports --remote --file schema.sql`
4. `npx wrangler deploy`. The first time, it asks you to choose a `workers.dev` name. It prints the
   address, such as `https://azerpg-reports.yourname.workers.dev`.
5. Put that address in the app: in `client/lib/services/reports/reply_report_service.dart`, give
   `reportAddress` a default:

   ```dart
   const reportAddress = String.fromEnvironment(
     'AZERPG_REPORT_URL',
     defaultValue: 'https://azerpg-reports.yourname.workers.dev',
   );
   ```

6. Commit both changes. Neither value is a secret.

To check it, run the app, press the flag under a reply and send a report. Then read it as below.

## Read the reports

In the [dashboard](https://dash.cloudflare.com), open the `azerpg-reports` D1 database and its
console, or in this folder:

```bash
npx wrangler d1 execute azerpg-reports --remote --command "SELECT received, reason, note, reply, provider, model, app FROM reports ORDER BY received DESC LIMIT 20"
```

Nothing tells you when a report comes in, so look regularly. Google expects reports to inform how the
app filters content. Reports hold what players typed and what models wrote: do not paste them in
public issues.

## Change it

`node --test` runs the tests, with nothing to install. `npx wrangler dev` runs it on your computer
with its own empty database (`npx wrangler d1 execute azerpg-reports --local --file schema.sql`
first). `npx wrangler deploy` publishes a change. The limits are in `src/report.js`.

Keep the name `azerpg-reports`: the Google Play bundle check looks for it.
