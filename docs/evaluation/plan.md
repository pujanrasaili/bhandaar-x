# Evaluation plan: BhandaarX

## Aim
Find out whether shopkeepers and shop assistants can use BhandaarX to complete everyday tasks
without help, and what confuses them.

## Method
Moderated usability test on a real Android phone, with think-aloud and a short questionnaire.
5–10 participants, one at a time, about 20 minutes each.

## Participants
Shopkeepers or shop assistants recruited from our own contacts (the survey was anonymous, so
survey respondents cannot be contacted). Adults only. If any participant is not a shopkeeper,
record this and list it as a limitation.

## Ethics
- Take part voluntarily; may stop at any time without giving a reason.
- Read the information note aloud and get verbal or written consent before starting.
- Anonymous: record only a code (P1, P2...), role and shop type. No names, phone numbers or photos.
- Use demo data only. Participants never enter their own business data.
- Anonymised data (participant codes only) is stored in the private project repository and on the team's laptops. No names or contact details are recorded.

## Setup (before each participant)
1. API running. Run `npm run fresh` to reset the demo shop.
2. Same phone, same network, app freshly signed out.
3. Prepare the observation sheet.

## Tasks
Staff login (`staff`):

| No | Task read to the participant | Success | Target time |
|---|---|---|---|
| T1 | Sign in to the app. | Reaches the Sell screen | 30 s |
| T2 | A customer called Ramesh buys 2 Wai Wai Noodles and 1 Sugar. Record the sale. | Sale confirmed, total Rs. 160 | 90 s |
| T3 | Find which products are running low. | Finds Tea Leaves and Toothpaste | 60 s |
| T4 | Check what you sold today. | Opens "My sales" | 45 s |

Admin login (`admin`):

| No | Task | Success | Target time |
|---|---|---|---|
| T5 | Add a new product: Biscuit, cost 18, selling price 25, opening stock 40. | Product appears in the list | 120 s |
| T6 | How much did you sell and earn today? | States the Sales and Estimated profit figures as shown on Home (Rs. 160 and Rs. 25 if T2 was completed) | 30 s |
| T7 | You paid Himal Traders Rs. 500 in cash. Record it. | Balance falls from Rs. 1,300 to Rs. 800 | 90 s |

## Moderator rules
Read the task exactly as written. Do not hint. If the participant is stuck for 60 seconds, or asks
for help, record "needed help" and give the smallest hint. Do not defend the design during the session.

## Data to record for every task
Completed without help (Y/N), needed help (Y/N), time in seconds, number of errors (error messages
or wrong screens), and comments or quotes.

## After the tasks
1. System Usability Scale (10 statements, 1–5 scale; Brooke, 1996):
   1. I think that I would like to use this system frequently.
   2. I found the system unnecessarily complex.
   3. I thought the system was easy to use.
   4. I think that I would need the support of a technical person to be able to use this system.
   5. I found the various functions in this system were well integrated.
   6. I thought there was too much inconsistency in this system.
   7. I would imagine that most people would learn to use this system very quickly.
   8. I found the system very cumbersome to use.
   9. I felt very confident using the system.
   10. I needed to learn a lot of things before I could get going with this system.
2. What was easiest? What was confusing? What is missing or would you change?
3. Would you use this in your shop? (Yes / Maybe / No)

SUS scoring: for odd items subtract 1 from the score; for even items subtract the score from 5;
add all ten values and multiply by 2.5 (result 0–100).

## Success criteria
- At least 80% of tasks completed without help overall.
- Median SUS of at least 68 (commonly cited as the average).
- No critical error (for example a wrong sale recorded without the user noticing).

## Analysis
Per task: completion rate and median time. SUS per participant and the mean. Group comments into
themes and rank each problem as critical, major or minor. State what you changed because of it
and what you leave for future work.

## Limitations (write honestly)
Small convenience sample, demo data, one phone model, tests on our own laptop network, and
moderator presence may influence behaviour. Results show usability problems, not statistical proof.

## References
- Brooke, J. (1996) "SUS: a quick and dirty usability scale", in Jordan, P.W. et al. (eds) *Usability Evaluation in Industry*. London: Taylor & Francis, pp. 189–194.


## Counting & Session Rules
- **Role switch before T5:** Task T1 tests login using the `staff` credentials (`staff` / `staff123`). Before T5, the moderator signs out and signs in as `admin` (`admin` / `admin123`) for the participant; this switch is not timed or scored.
- **Needed help (`Y/N`):** Recorded as `Y` whenever the moderator gives any hint (after 60 s stuck or on request).
- **Errors (integer):** Count every error message shown, wrong screen opened, wrong value entered, or backtracking step.
- **Timing & cut-off:** Timing starts when the moderator finishes reading the task and stops at the success state. At 180 seconds, stop the task and record `completed_unaided = N`.
- **SUS language note:** If SUS statements are read aloud or explained in Nepali, note that the spoken Nepali explanation is not a validated translation of Brooke (1996) and record this as a study limitation.

## Role-Appropriate Task Allocation
- **Shopkeepers / owners (`P` codes with owner/admin responsibilities):** Complete all 7 tasks (`T1`–`T4` under `staff` login, then `T5`–`T7` under `admin` login).
- **Shop assistants (`P` codes with counter-staff responsibilities):** Complete `T1`–`T4` under `staff` login only, as assistants do not add products, view profit figures, or pay suppliers in daily shop operations. Each participant's SUS score reflects the screens they actually used.
