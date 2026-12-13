# Security and privacy

Guest mode stores both players’ data locally in a shared Hive box without additional encryption. Passing the device hides prior controls. It does not protect against access to device storage, backups or browser developer tools. Local check-ins and letters are shared. Time capsules are a visual lock based on the device clock. Get consent before storing or sharing any content.

Photos are re-encoded for size and metadata removal. Local exports are readable JSON containing private text, photos and sealed messages. Deleting a question does not delete separately saved memories. Erasing the local diary replaces the current record. Storage remnants and backups may remain. Deleting an online account does not erase local records on either device.

For online mode see AUTH.md and DATABASE.md. The private schema and authenticated functions keep answers hidden until both players answer. Database operators remain trusted. Use HTTPS, restrict redirects, rotate keys, limit abuse, review database grants and define support and retention procedures before deployment. Never ship a service-role key. No end-to-end encryption is claimed.

## Draft disclosures for review

HugShuffle is for adults. Both participants can skip any activity. The app does not provide relationship counseling. Do not upload content without permission. Local storage may be erased. Optional online play sends account information, pairing requests and answers to the configured Supabase service. The app has no advertising or behavioral analytics SDK. Platform providers may process technical logs.

Before publication identify the operator, legal basis, contact details, retention periods, processors and applicable rights. Obtain legal review of terms, privacy disclosures, consent flows, reporting and store forms.
