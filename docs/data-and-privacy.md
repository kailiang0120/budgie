# Data and privacy

Expense, budget, goal, profile, and analysis records are stored locally in Drift. Dated exchange rates and pending notification drafts use SharedPreferences on the device.

When enabled, notification-derived expense text and selected financial context may be sent to the Budgie FastAPI backend for structured extraction or analysis. Background services remain on the device; Firebase and placeholder cloud synchronization have been removed.

Do not log notification bodies, merchant names, amounts, user identifiers, or complete API request payloads. Debug logging should identify an endpoint or operation without exposing financial content.

The backend URL can be overridden at build time with `BUDGIE_API_BASE_URL`. Keep production credentials and platform configuration outside source control.
