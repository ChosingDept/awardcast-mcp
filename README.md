# AwardCast MCP server

An [MCP](https://modelcontextprotocol.io) server over public US federal contracting data.
Free, hosted, and no account or key required.

```
https://awardcast.ai/mcp
```

It lets an agent query the federal contracting record directly instead of scraping it: open
solicitations from SAM.gov, buying profiles for federal agencies, award history for
contractors, contracts heading to recompete, and historical closing-price ranges.

> The server is hosted; there is no source here. This repository exists so the endpoint has a
> canonical page, so the notes at the bottom are findable by the next person building one of
> these, and to hold the one-file bridge below for clients that only speak stdio.

| | |
|---|---|
| Endpoint | `https://awardcast.ai/mcp` |
| Transport | Streamable HTTP |
| Authentication | none |
| Registry | [`ai.awardcast/federal-contracts`](https://registry.modelcontextprotocol.io/v0.1/servers?search=ai.awardcast) |
| Discovery card | [`/.well-known/mcp.json`](https://awardcast.ai/.well-known/mcp.json) |

## Connect

**Claude** — add it as a custom connector with the URL above.

**ChatGPT** — Settings → Apps → Advanced → Developer mode, then add the URL above.

**Anything else** — point your MCP client at the URL. It is a plain Streamable HTTP endpoint.

**A client that only speaks stdio** — the `Dockerfile` here is a bridge, not a second copy of
the server. It forwards stdio to the same public endpoint:

```bash
docker build -t awardcast-mcp .
docker run -i --rm awardcast-mcp
```

Nothing is stored in the image and there is no key to pass. Point `MCP_URL` elsewhere if you
are testing against another host.

**A terminal**, to see it work before wiring anything up:

```bash
curl -s -X POST https://awardcast.ai/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
```

## Tools

| tool | what it answers |
|---|---|
| `search` | One search across agencies, contractors and open solicitations. Returns ids and citable URLs. |
| `fetch` | Opens the full record behind an id from `search`. |
| `open_solicitations` | What is open for bid right now, from SAM.gov, with agency, NAICS and place of performance. |
| `upcoming_recompetes` | Contracts nearing expiry that are likely to be recompeted, with the incumbent and current value. |
| `agency_profile` | How an agency buys: award counts, competed share, price per NAICS category, its largest contractors. |
| `contractor_profile` | A company's federal history: wins, total obligated, median win, agencies served, set-aside status. |
| `price_band` | Historical closing-price range (p10 / median / p90) for an agency and NAICS pair, plus average offers. |
| `track_record` | How accurate the forecasts are, scored against real awards. |

`search` and `fetch` are named and shaped to ChatGPT's deep-research contract; see the notes
below for why that matters.

## What is not here

The predicted closing price for one specific open solicitation is a paid product and is
deliberately **not** exposed as a tool. Everything reachable through this endpoint is data that
is already public and free on the site.

## Accuracy

Every forecast is scored against the real award once FPDS publishes it. As of August 2026:
81% of awards landed inside the 80% forecast band across 27,328 solicitations, on a temporal
holdout — the model only saw solicitations that closed before the test window. Median error
46.7%, against a 61.4% category-median baseline. It is weakest on the $1M–$10M band, at 76.8%
coverage.

The live scorecard, including that weak band, is at
[awardcast.ai/track-record](https://awardcast.ai/track-record).

## Data

USASpending / FPDS award records and SAM.gov contract opportunities. Public data, aggregated.
AwardCast is not affiliated with the U.S. government.

## Notes for anyone building a remote MCP server

Three things that cost us time and were not in any documentation we could find.

**1. ChatGPT's deep-research path requires two specifically named tools.** To be eligible for
deep research and company knowledge — the ChatGPT flows that cite sources — a server must
expose exactly two tools named `search` and `fetch`, with a fixed schema, returning
`structuredContent` **in addition to** `content`. Name them anything else and you are silently
ineligible: no error, no warning, you simply never appear. If you use the TypeScript SDK, note
that `structuredContent` is only emitted when the tool declares an `outputSchema`.

**2. `/.well-known/mcp.json` is not a discovery channel.** Nothing crawls domains looking for
it; it is a proposed convention. What actually distributes a server today is the
[official registry](https://registry.modelcontextprotocol.io), and entry there is by active
submission, with namespace ownership proven by a DNS TXT record.

**3. Testing AI-crawler blocking with a spoofed User-Agent measures nothing.** Behind a CDN,
`curl -A "…GPTBot…"` comes from *your* IP, and CDNs verify bots by source IP. The 403 you get
is correct — it is rejecting a forged UA, not enforcing your policy. We spent a while believing
we were blocked while the CDN's own crawler panel showed OAI-SearchBot pulling 749 kB a day.
For ground truth, read the CDN's crawler analytics or your origin logs filtered by the
vendor's published IP ranges.

One more, smaller: if you make your endpoint's URL public, decide what a **browser** gets. A
stateless MCP server correctly answers `405` to `GET`, which is right for clients and useless
for the person who clicks your link. Ours negotiates on `Accept`: MCP clients get the 405,
browsers get a page.

## About

Built by [ChosingDept](https://chosingdept.com) as part of
[AwardCast](https://awardcast.ai), which forecasts what US federal contracts will close for
before you bid.

Questions or a broken result: open an issue here, or support@awardcast.ai.
