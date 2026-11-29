# 09 · Open questions

Things the team has not decided. **Agents: do not guess. Use the default in the last column until a human changes it,** and add new questions at the bottom.

| # | Question | Why it matters | Default for now |
|---|---|---|---|
| 1 | **Who vets individual teachers?** A madrasa vets its own staff, but an individual teacher has nobody above them. | Child safety and trust. Judges and parents will ask. | Individual teachers can only teach students whose parent invited or accepted them directly. No public listing of individuals until a vetting process exists. |
| 2 | **Is the teacher's video included in recordings,** or audio only? | Storage size and privacy. | Audio only. |
| 3 | **Which English translation?** | It must have a licence that allows use in an app. | Pick one whose licence clearly allows it, record it in `DISCLOSURES.md`, and make it swappable. |
| 4 | **Which mushaf layout is the default?** Madani 15-line, or IndoPak, which many UK madrasas use. | Children should see the print they learn from. | Madani 15-line for the hackathon; layout is a per-student setting. |
| 5 | **Does a listening parent see the teacher's video,** or hear audio only? | Bandwidth and what "listen in" means. | Same as the student: sees and hears the teacher. |
| 6 | **How does a young child sign in?** They may not have a phone or email. | The student flow must be easy. | A short code shown in the parent's app; the child can also use the parent's device. |
| 7 | **Can a student have two teachers at once** (e.g. one for reading, one for hifz)? | Affects the assignments table and who can call. | Yes, the table allows several active assignments. The UI shows one for the hackathon. |
| 8 | **Who can change a student's teacher** when the old one is an individual? | Nobody else is in that organisation. | The parent can end an assignment at any time. |
| 9 | **Group classes:** one teacher, several students in a call? | The original idea had classes of up to 5. | One-to-one only for now. `seats` limits the number of students per organisation. |
| 10 | **How are parent updates delivered** outside the app (SMS, WhatsApp, email)? | Many parents will not open an app. | In-app only for the hackathon. |
| 11 | **The product name.** | Needed for the brief and the app title. | "Madrasa Platform". |
| 12 | **Which hifz method exactly?** Sabak / sabqi / manzil is assumed. | The team said "at least one hifz method". | Sabak / sabqi / manzil. |
| 13 | **Self-hosted or cloud backend for launch?** | Cost and the one-server goal. | Cloud free tiers for the hackathon, self-host after. |
| 14 | **Can a parent message the teacher?** The design prototype shows a parent ↔ teacher message thread (asked for in design feedback, 28 Nov). | It is a new feature and a new table; it must never become a teacher ↔ child chat (hard rule 2). | Design only for now. If built: parent accounts only, the madrasa admin can read every thread, no attachments. |
