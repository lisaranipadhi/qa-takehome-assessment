# Booking website QA assessment

This assessment covers how guests find a room, review a quote and contact the owner, and how the owner manages rooms, bookings and messages. It also checks the standalone booking API and uses a sample database to investigate room availability, overlapping stays and payment totals.

### [Watch the video walkthrough](https://drive.google.com/file/d/11TZUHFjrh7ciZSed7t-SSm6CwcfsBwQB/view?usp=sharing)

## Submission index

| Part | Deliverable | What it contains |
| --- | --- | --- |
| 1. Product understanding | [Report pg 1–2](report/report.pdf#page=1) | Guest and owner goals, core journeys, business risks and questions for the product owner. |
| 2. Exploratory testing | [Report pg 2–7](report/report.pdf#page=2) | Three sessions covering the admin area, the API calls behind browser actions, and guest enquiries through to the owner’s inbox. |
| 3. Test case design | [Test cases](test-cases/test-cases.csv) | 35 cases with steps and expected results. Eight are marked for automation first, with reasons. |
| 4. API testing | [Report pg 8–13](report/report.pdf#page=8) · [Postman collection](api/collection.json) · [Postman environment](api/environment.json) | 19 collection requests covering the booking lifecycle, authentication, permissions and website availability. The report includes request and response evidence. |
| 5. SQL data verification | [SQL queries](sql/queries.sql) | Four queries for confirmed bookings and value per room, repeat guests, rooms free for a date range, and nights booked in March 2026. |
| 6. Bug reports | [Report pg 13–18](report/report.pdf#page=13) | Nine issues with reproduction steps and evidence, including a negative guest quote, overlapping confirmed stays and excess captured charges. |
| 7. Test strategy | [Report pg 19–21](report/report.pdf#page=19) | Test pyramid, smoke and regression suites, release checklist, quality measures and five prioritised improvements. |
| 8. Automation | [Frontend Robot suite](automation/frontend.robot) · [API Robot suite](automation/api.robot) | Six browser tests and three API tests. The API suite makes 20 requests in a full run, including an eight-request booking chain. |

## Test environment

- **Browser tests** covered the guest and owner views on `automationintesting.online`. Chrome DevTools captured the website requests. The SeleniumLibrary suite uses headless Chrome.
- **API tests** used Robot Framework with RequestsLibrary and Postman. Standalone bookings used `restful-booker.herokuapp.com`.
- **Database checks** used a PostgreSQL sample booking dataset.

## AI assistance

ChatGPT was used in various parts for this assessment like:

- Breaking down the task into actionable parts.
- Converting analysis draft into finished test cases.
- Correcting advanced SQL queries.
- Creating API docs tables from collected endpoints.
- Drafting postman collection and creating scripts to pass data from one call to another.
- Improving wordings and sentence structures.
