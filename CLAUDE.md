# Pathways: instructions for Claude Code

## What this app is

Pathways is a small Rails app for a Chicago Booth personal finance class project (Prof. Pascal Noel). A high school student picks a career, a city and an education path. The app shows what their paycheck, rent, loan payment and safety net could look like.

The one message: **a salary is not a paycheck.**

This is a class demo, not a product. It will be shown live in a 10 minute presentation. Keep everything simple. A working, correct, small app beats a big one.

## How we work (read this first)

1. **One small step at a time.** Do only the step I ask for. Do not start the next step.
2. **Plan before code.** Before changing anything, tell me in 3 to 6 lines what you will create or change. Then do it.
3. **Stop and show me.** After each step, tell me what changed, how to see it (URL or command), and what you did not do. Run `bundle exec rspec` and `bundle exec standardrb --fix` first, and suggest a commit message. I will do the commit myself.
4. **Follow the template.** This app was generated with the firstdraft Rails application template (see "Stack and commands" below). Reuse what it set up. Do not replace or remove anything it configured unless I ask.
5. **Ask before adding a gem or a big dependency.** Prefer plain Rails (Hotwire) and plain Ruby.
6. **Keep code simple.** Clear names, small methods, no clever abstractions. I need to understand every file.
7. **Explain finance in plain words.** When you write finance code, add a one line comment saying what it means.

## Stack and commands (from the template)

- Rails 8, PostgreSQL, JavaScript bundled with **esbuild** (not importmap), Hotwire (Turbo and Stimulus). Stimulus controllers live in `app/javascript/controllers`.
- CSS: Bootstrap or Tailwind. Check which one the app uses and use only that one. Do not add a second CSS framework.
- Tests: **RSpec** with FactoryBot, Shoulda Matchers, Faker and SimpleCov. There is no Minitest. Put specs in `spec/` (for example `spec/services/take_home_spec.rb`).
- Code quality: StandardRB (Ruby), Herb (HTML+ERB), Bullet (N+1 warnings), AnnotateRb (schema comments on models), Brakeman.

Commands:
```bash
bin/dev                          # run the app (web, JS and CSS build)
bin/rails db:setup               # create, migrate and seed
bin/rails db:reset               # wipe and re-seed (dev only)
bundle exec rspec                # run tests
bundle exec standardrb --fix     # lint and auto-fix Ruby
bundle exec herb analyze .       # check HTML+ERB
```

Not wanted: **Ahoy, Blazer, Skylight, Rollbar, Honeybadger.** This app must not track or store anything about students. If any of these are in the Gemfile, tell me in step 1 and do not build on them. Leave login and accounts out: the template does not add auth and this app has none.

Primary keys: say in step 1 whether the app uses integer ids or UUIDs. Either is fine, but tell me.

## Real data

Careers, cities and wage estimates now hold real data, loaded by `db/seeds.rb` from `db/data/careers.json` and `db/data/cities.json` (20 careers, 7 cities, 140 local wage rows). Seeds are safe to run twice: rows are found by `slug` and updated. Defaults in the app are looked up by slug (`registered-nurse`, `chicago`, `austin`).

- Wages: BLS OEWS May 2025 (national and metro). Rent: HUD Fair Market Rent FY2026. Home prices and typical rent: Zillow. State tax: Tax Foundation 2026 flat rates (simplified).
- `as_of` is a real date (careers and wage rows: 2026-05-15; cities: 2025-10-01). The original text is kept in `as_of_label` (careers, wage_estimates) and in `rent_as_of`, `state_tax_as_of`, `zillow_as_of` (cities).
- JSON null becomes `nil`, never 0. The UI shows "Data coming soon" for nil.
- `Career#salary_for(city)` returns the city's local median, or the national median when the local one is nil, plus a `local` flag saying which was used. The salary rule lives there, not in views.
- `City#display_name` is the name plus state ("Chicago, IL"). Use it wherever a city name is shown.
- The app-level nurse in Chicago now uses the real local median, **100,490** (not 97,550). The 97,550 test values below still hold for the tax and loan services, which take explicit inputs. App-level specs pin the old round numbers with `spec/support/pinned_numbers.rb`; the real values are checked in `spec/db/seeds_spec.rb`.
- Estimates: `education_levels` and `assumptions` are our own estimates, not real data (`source` "ESTIMATE", `as_of` a fixed date written once in `db/seeds.rb`). Every page shows a permanent notice: "Salary, rent and taxes use real data. Education costs and food, transportation and fun are estimates."
- There is no utilities line. HUD Fair Market Rent already includes basic utilities, so the budget row is "Rent (includes basic utilities)".
- Unknown values are `nil`. Never show NaN, never crash, never guess a number.

## Data model (keep it this small for now)

| Table | Columns |
|---|---|
| `careers` | name, slug (unique), category, plain_description, p10, median, p90 (national), soc_code, bls_title, national_employment, wage_p25_national, wage_p75_national, hourly_median_national, pay_basis_note, source_url, most_concentrated_cities, source, as_of, as_of_label |
| `cities` | name, slug (unique), state, metro_area, bls_area_code, hud_fmr_area, rent_0br_monthly, rent_1br_monthly, rent_2br_monthly, rent_roommate_share_monthly, rent_source, rent_source_url, rent_as_of, median_home_price, typical_rent, zillow_as_of, zillow_source, zillow_source_url, state_income_tax_rate, state_tax_note, state_tax_source, state_tax_source_url, state_tax_as_of, source, as_of |
| `wage_estimates` | career_id, city_id (nil means national), annual_median (local), wage_p10, wage_p25, wage_p75, wage_p90, hourly_p10, hourly_median, hourly_p90, local_employment, jobs_per_1000, location_quotient, employment_rse_pct, wage_rse_pct, data_reliability ("normal" or "lower"), source, source_url, as_of, as_of_label |
| `education_levels` | name, typical_borrow, source, as_of |
| `assumptions` | key, value, min, max, source, as_of |

Do **not** create `users`, `scenarios`, or saved profiles. The student's choices live in the URL params only.

`wage_estimates` holds the salary for each career in each city, because the city comparison needs different pay per city. Every career has one row per city (20 careers x 7 cities). `education_levels` is a simple global list for now. Linking real pathways to specific careers comes later with real data.

Added later, only when I ask: housing metrics for rent vs buy.

Starting `assumptions`: savings_rate 0.15 (min 0.05, max 0.30), safety_net_months 3 (min 1, max 6), loan_rate 0.0652, loan_years 10, food 600, transport 300, fun 400 (the last three are monthly dollars, the same in every city for now).

## Where the math lives

All finance math goes in `app/services/` as plain Ruby classes. No math in controllers or views. Every service gets an RSpec spec in `spec/services/`.

- `FederalTax`, `PayrollTax`, `StateTax`, `TakeHome`
- `RentAffordability`
- `EmergencyFund`
- `StudentLoan`
- `CityComparison` (later)
- `UserCost` (rent vs buy, last)

## The math (single filer, tax year 2026, wages only)

**Take-home = gross, minus federal income tax, minus payroll tax, minus state income tax.**

Federal: taxable income = max(0, gross - 16,100). Apply these brackets marginally:

| Taxable income | Rate |
|---|---|
| $0 to $12,400 | 10% |
| $12,400 to $50,400 | 12% |
| $50,400 to $105,700 | 22% |
| $105,700 to $201,775 | 24% |
| $201,775 to $256,225 | 32% |
| $256,225 to $640,600 | 35% |
| Over $640,600 | 37% |

Payroll (employee share): 6.2% Social Security on wages up to $184,500, plus 1.45% Medicare on all wages, plus 0.9% extra Medicare on wages above $200,000.

State: flat rate from the `cities` table times gross. Label it a simplified estimate.

Rent: annual = 12 x monthly. Left after rent = take-home - annual rent.
Rent share = annual rent / gross. Label: Affordable (30% or less), Cost-burdened (over 30% up to 50%), Severely burdened (over 50%).
Also show average federal rate (federal tax / gross) and the marginal bracket.
(The mockup uses different rent labels and cutoffs. Ignore those. Use the labels above, with the mockup's check, "!" and "x" icons next to the text.)

Salary bar (yearly dollars): federal tax, payroll tax, state tax, rent and student loan (12 x the monthly loan payment from `StudentLoan`, not figured again), sorted from smallest to largest, then "Left after rent and loan" always last. Parts worth $0 stay in the legend with zero width. The "Left after rent" card and the compare row stay rent-only (before the loan payment, food and other costs). A segment shows its % label when it reads as 5% or more, with a compact label under 7% wide. `StudentLoan#total_interest` is total repaid minus the amount borrowed, and the Student loan card shows it.

Student loan: M = L x r x (1+r)^n / ((1+r)^n - 1), where L = amount borrowed, r = monthly rate (annual rate / 12), n = number of monthly payments. If the rate is 0, M = L / n.

Monthly budget (this matches the mockup):
- Monthly savings = savings_rate x yearly gross salary / 12. The savings rate is a share of salary before taxes (the course suggests about 15% for retirement), not of take-home pay.
- Monthly expenses = rent + loan payment + food + transport + fun. (Rent already includes basic utilities.)
- Money left = monthly take-home - monthly expenses - monthly savings. If it is negative, show a clear warning ("Your spending and savings are more than your take-home pay").
- Safety net target = safety_net_months x monthly expenses.
- Time to build = target / monthly savings, in months (show "never" if savings is 0).

Amount borrowed comes from the Education dropdown (typical amount) and the borrow slider can change it. Loan payment uses the loan formula above.

Rent vs buy (last): yearly user cost = P x [ B x r_b + (1 - B) x r_s + property_tax + maintenance + insurance - price_growth + T/N ]. Build only when I ask.

## Test values (write these as RSpec examples, they must pass)

1. **Nurse in Chicago:** gross 97,550, rent 1,581 per month, Illinois 4.95%.
   Taxable 81,450. Federal 12,631. Payroll 7,463 (7,462.58). State 4,829 (4,828.73). Take-home 72,628 (72,627.70), about 6,052 per month.
   Rent 18,972 per year, 19.4% of gross, Affordable. Left after rent 53,656, about 4,471 per month.
   Average federal rate 12.9%. Marginal rate 22%.
2. **Zero income:** gross 0 gives all zeros, no errors.
3. **Social Security cap:** gross above 184,500 stops adding the 6.2%.
4. **Additional Medicare:** the 0.9% applies only above 200,000.
5. **Rent boundaries:** exactly 30% is Affordable. Exactly 50% is Cost-burdened.
6. **Loan:** 0% interest, 12,000 over 10 years is 100 per month. 30,000 at 6.52% over 10 years is about 340.95 per month.
7. **Budget and safety net (nurse in Chicago, 15% savings, 3 months, rates from assumptions):**
   - With no loan: monthly savings 1,219.375 (15% of gross 97,550, divided by 12), expenses 2,881, target 8,643, about 7.1 months to build, money left about 1,951.93.
   - With a $40,000 loan: loan payment about 454.60, expenses about 3,335.60, target about 10,007, about 8.2 months to build, money left about 1,497.33.
   - Real seeded data, nurse with a $40,000 loan (`spec/requests/real_data_end_to_end_spec.rb`): Chicago take-home 6,212.54 a month, expenses 3,335.60, savings 1,256.125 (15% of gross 100,490 / 12), money left 1,620.81, 7.97 months to build. Austin take-home 6,474.63, expenses 3,316.60, savings 1,223.625, money left 1,934.41, 8.13 months.

If code gives a different answer, find out why. Do not force the numbers to match.

## Build order

Do these in order, one per request. Stop after each.

1. [ ] **Orient.** Read the repo (Gemfile, README, config, `spec/`, `app/javascript`, `db/`). Confirm the stack above, which CSS framework is used, integer ids or UUIDs, and whether any unwanted gems (Ahoy, Blazer, Skylight, Rollbar) are present. Check that `bin/dev` and `bundle exec rspec` run. Change nothing.
2. [ ] **Schema and dummy seeds.** Migrations, models, validations, seeds. Show me `schema.rb`.
3. [ ] **Skeleton pages.** Layout, colors, nav, and the page structure from the UI reference, with real controls (career, city, education) wired to the dummy data. Show the dummy salary and rent, but no tax math yet.
4. [ ] **Tax math.** `FederalTax`, `PayrollTax`, `StateTax`, `TakeHome` with tests. All test values above pass.
5. [ ] **Connect math to results.** Show take-home (annual and monthly), rent, left after rent, affordability label.
6. [ ] **Budget picture.** One simple stacked bar (plain HTML and CSS) of where gross pay goes, plus a text summary of the same numbers.
7. [ ] **Education and loan.** Pathway dropdown, borrow amount control, loan payment, effect on monthly cash flow. Keep tuition separate from salary.
8. [ ] **Safety net.** Savings rate and months controls, time to build.
9. [ ] **City comparison.** Pick a second city, show both side by side with a difference column.
10. [ ] **Real data, one table at a time.** Replace dummy rows with real ones. Start with `careers` (BLS OEWS national file). Then `cities`. Then pathways.
11. [ ] **Local metro wages.** New table and a "local vs national" label.
12. [ ] **Rent vs buy** (optional, last).
13. [ ] **Polish.** Burgundy and cream colors, keyboard access, labels, a limitations footer, README.

## UI reference

`docs/design/pathways.html` is a working visual mockup (one file, with its own CSS and JavaScript). Use it as a **visual reference only**:

- Rebuild the look and layout in ERB views and Tailwind. Do not use React. Do not copy the file into `app/` or `public/`.
- Copy the colors and fonts from the `:root` block at the top into the Tailwind theme (burgundy, cream, gold, charcoal).
- Match these parts: the header with two tabs (Simulator, Compare cities), the data notice banner (now a permanent notice, see "Real data"), the controls card on the left, the burgundy hero card with the big monthly take-home number, the stacked bar with a legend and a text summary, the rent badge, the two tax stats, the monthly budget table, the safety net card, and the comparison table with a difference column.
- **Do not port the JavaScript math.** All finance math stays in Ruby services (see "Where the math lives"). The only JavaScript allowed is a small Stimulus controller that submits the form when a control changes, plus the "What's this?" pop-overs.
- The mockup simplifies some math (flat 7.65% payroll tax, different rent labels, a 6.5% loan rate). Where the mockup and this file disagree, **this file wins**.

## Screen rules

- Plain language, about 8th grade reading level. Round numbers for display.
- Results update when a control changes. Avoid submit buttons where easy (Turbo Frame plus a small Stimulus controller). If this is hard, a simple form with one button is fine for now.
- Readable on a projector (1024 x 768) and a tablet.
- Every control has a label. Never use color alone to show a status (add the text label).
- Short "What's this?" notes for: gross salary, take-home pay, federal tax, payroll tax, state tax, median, rent affordability, emergency fund, student loans.
- Footer with limitations: salaries are estimates, median is not starting pay, simplified single filer, simplified state tax, no local taxes, rent is a one bedroom benchmark, "left after rent" is before food and other costs.

## Out of scope

User accounts, saved profiles, analytics or visitor tracking, college search, financial aid, family or children costs, social or sharing features, retirement matching (maybe later), anything not in the build order.

## Real data sources (for later steps, not now)

- National wages: BLS OEWS May 2025 national file (`national_M2025_dl.xlsx`). Keep only rows where `O_GROUP` is `detailed`. Treat `*` and `#` as nil. Key on `OCC_CODE`.
- Metro wages: BLS OEWS May 2025 metro file.
- Rent: HUD Fair Market Rent FY2026, 1 bedroom.
- Federal rules: IRS Rev. Proc. 2025-32.
- Loan rate: Federal Student Aid, 2026-27 undergraduate rate (6.52%).
- Every real row needs `source` and `as_of`.
