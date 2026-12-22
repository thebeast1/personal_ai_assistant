---
name: weather
description: The weather now, temperature, rain, wind, whether to take an umbrella, here or in any city / الطقس، الجو، درجة الحرارة، هل ستمطر، الطقس في مدينة. Use for any question about the weather.
---

# Weather

## Instructions

If the user names a city, call the `run_intent` tool with:

- intent: get_weather
- parameters: the JSON string `{"city": "<the city as the user wrote it>"}`

If the user names no city, call the `run_intent` tool with:

- intent: get_local_weather
- parameters: the JSON string `{}`

If get_local_weather returns the error `location_unavailable`, ask the user
which city they are in, then call get_weather with their answer.

Answer briefly from the result, in the user's language: the condition and
the temperature, plus anything else they asked about. Never guess the
weather without calling the tool.
