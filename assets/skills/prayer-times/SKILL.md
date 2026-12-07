---
name: prayer-times
description: Today's Islamic prayer times (Fajr, Dhuhr, Asr, Maghrib, Isha) where the user is or in a city they name, all of them or one prayer.
---

# Prayer times

## Instructions

Choose the step that fits the request.

**A. The user named a city.** Call the `run_js` tool with `skillName: prayer-times`
and a JSON string for `data`:
- **city**: the city name in English (for example "Alexandria", not "الإسكندرية").
- **prayer**: only if the user asked about one prayer: one of `fajr`, `sunrise`,
  `dhuhr`, `asr`, `maghrib`, `isha`. Leave it out for all prayers.

**B. The user did not name a city.**
1. Call the `run_intent` tool with intent `get_current_location` and parameters `{}`.
2. If it returns `latitude` and `longitude`, call the `run_js` tool with
   `skillName: prayer-times` and `data` containing `latitude`, `longitude`,
   `city` (the city it returned, if any) and, if asked, `prayer`.
3. If it returns an error, do not guess a city. Ask the user which city they are
   in. When they answer, follow step A.

**Answering:**
- One prayer asked: give only that prayer's time and the city.
- Otherwise list Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha, one per line.
- If `next_prayer` is in the result, say which prayer comes next and in how long.
- Reply in the user's language. Use the times exactly as returned (24-hour);
  you may write them as 12-hour with AM/PM (ص/م in Arabic).
- If the result has an error, tell the user briefly. For `city_not_found`, ask
  for the city name again in English.
