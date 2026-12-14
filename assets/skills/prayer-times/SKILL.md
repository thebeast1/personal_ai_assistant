---
name: prayer-times
description: Today's Islamic prayer times / مواقيت الصلاة (Fajr, Dhuhr, Asr, Maghrib, Isha) where the user is or in a city they name, all of them or one prayer. Only when the user asks about prayer; for "what time is it" / "كم الساعة" use current-time.
---

# Prayer times

## Instructions

Choose the step that fits the request.

**A. The user named a city.** Call the `run_js` tool with `skillName: prayer-times`
and a JSON string for `data`:
- **city**: the city name exactly as the user wrote it, in Arabic or English
  (for example "الإسكندرية", "المنصورة" or "Alexandria"). Do not translate it.
- **prayer**: only if the user asked about one prayer: one of `fajr`, `sunrise`,
  `dhuhr`, `asr`, `maghrib`, `isha` (الفجر، الشروق، الظهر، العصر، المغرب، العشاء).
  Leave it out for all prayers.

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
- `local_time` is the time now at that place. Mention it only if the user asked
  for the time, and only as returned: never write any other current time.
- Reply in the user's language. In Arabic, name the prayers الفجر، الشروق،
  الظهر، العصر، المغرب، العشاء.
- Use the times exactly as returned (24-hour); you may write them as 12-hour
  with AM/PM (ص/م in Arabic).
- If the result has an error, tell the user briefly. For `city_not_found`, ask
  the user to check the city name.
