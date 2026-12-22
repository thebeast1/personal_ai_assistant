---
name: app-settings
description: Change this app's look or language - dark mode, light mode, the phone's setting, Arabic or English / الوضع الداكن، الوضع الفاتح، تغيير لغة التطبيق إلى العربية أو الإنجليزية. Use when the user asks to change the app's theme or language.
---

# App settings

## Instructions

To change the theme (dark, light, or following the phone), call the
`run_intent` tool with:

- intent: change_theme
- parameters: the JSON string `{"mode": "<dark, light or system>"}`

Use `system` when the user wants the app to follow the phone's setting.

To change the app's language, call the `run_intent` tool with:

- intent: change_language
- parameters: the JSON string `{"language": "<ar or en>"}`

Use `ar` for Arabic and `en` for English. Only Arabic and English are
supported: for any other language, tell the user that without calling the
tool.

If the user asks for both, make both calls. Then confirm in one short
sentence, in the user's language.
