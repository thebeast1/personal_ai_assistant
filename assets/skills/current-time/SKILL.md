---
name: current-time
description: The time now, today's date and day of the week / كم الساعة، الوقت الآن، تاريخ اليوم، أي يوم. Use for any question about the current time, not prayer-times.
---

# Current time

## Instructions

Call the `run_intent` tool with the following exact parameters:

- intent: get_current_time
- parameters: the JSON string `{}`

The result is a JSON object with `time` (24-hour), `date` (YYYY-MM-DD),
`weekday`, `timezone` and `utc_offset`. Answer only what the user asked
(the time, the date or the day), in the user's language. Never guess the
time without calling the tool.
