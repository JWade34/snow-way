# App Store and "ski app" search research (2026-11-30)

Sources: Apple's public iTunes Search API (top results per term, US store, 2026-11-30; rating counts in brackets) and
Google Ads monthly US volumes via DataForSEO (12-month average, winter peak in brackets). SnowWay launched 11/30 and
doesn't rank in the top 15 for any term yet (new apps take days to index and need ratings).

## Who owns App Store search today
| Term | Top results | Read |
|---|---|---|
| snow forecast / snow forecast app | Snow-Forecast (1,076), **Powday (19)**, Snow Report & Forecast (4,029), OpenSnow (9,796), OnTheSnow (16,376) | Winnable: #2 has 19 ratings |
| snow report | OnTheSnow, OpenSnow, Slopes (88k), Snow Report & Forecast, Ski Utah | Hard top 3, weak below |
| ski report / ski conditions | OnTheSnow, OpenSnow, Slopes, then apps with 0 to 1 ratings | Top 5 reachable |
| ski weather | OpenSnow, OnTheSnow, Slopes, **Snow Days (16)**, **SNOW.fyi (15)** | Top 5 reachable |
| powder alert | **Powder Alert (1)**, JapowRadar (0), Cold Smoke (0) | Wide open: our core feature |
| snow alert | Snow Alerts (124), Snow Report & Forecast, SnowDex (0), Powday (19) | Wide open |
| snow totals | OnTheSnow, Snow Report & Forecast, OpenSnow, then weak | Top 5 reachable |
| ski resorts near me | OnTheSnow, Ski Utah, Slopes, Telluride, Skiresort.info (566), **Endless Peaks (14)** | Top 6 reachable |
| ski trip | Slopes, **Crystal Ski (2)**, **Snoji (0)** | Crew angle fits |
| ski app / ski tracker / skiing | Slopes, Ski Tracks, games | Tracker apps; we don't track runs. Don't chase |
| epic pass / ikon pass | My Epic, Ikon Pass (official apps) | Can't beat; keep as keywords for long tail |

Competitor names (OpenSnow, OnTheSnow) can't go in our keyword field (Apple rejects trademarks).

## Google demand for app searches (web pages, not App Store)
- "ski app" 1,900 (5,400 Dec/Jan). "best ski app" / "best skiing apps" / "best app for skiing" 170 each (590 Jan).
- "snow forecast app" 140 (390 Dec). "best snow forecast app" 90 (320). "snow report app" 70 (320). "ski resort app" 70.
- Brands: "opensnow" 22,200 (60,500 Feb), "onthesnow" 18,100 (60,500 Jan). Comparison and "alternative" queries
  had no measured volume but are what ChatGPT answers ("best free alternative to OpenSnow").

## 1.0.1 metadata (proposed)
- **Name (30):** `SnowWay: Ski Snow Forecast` (26). Singular "Forecast" matches the "snow forecast" query exactly.
- **Subtitle (30):** `Snow Report & Powder Alerts` (27). Was "Powder alerts & resort reports". Adds "snow report" and
  keeps "powder alert(s)", the most open term.
- **Keywords (100):** `resort,conditions,weather,snowboard,epic,ikon,indy,pass,totals,storm,mountain,widget,crew,trip,near` (99).
  Was `powder,resort,report,snowboard,epic,ikon,indy,alerts,weather,mountain,conditions,widget,crew,trip`. Words in the
  name and subtitle (snowway, ski, snow, forecast, report, powder, alerts) are dropped here because Apple already
  counts them; that frees room for totals, storm, pass, near.
- **Ratings** move rank more than any of this: the rating ask fires after email signup, alerts opt-in and crews.

## Web pages to build
1. `/best-ski-apps` (best ski app, best skiing apps, best snow forecast app, snow report app): honest comparison of
   SnowWay, OpenSnow, OnTheSnow, Slopes, Snow-Forecast, with sourced prices and what each is best at.
2. `/snowway-vs-opensnow` and `/snowway-vs-onthesnow`: side-by-side facts (free vs paid, alerts, passes, crews).
3. SoftwareApplication schema with the App Store link and rating (once there are ratings) on `/app`.
