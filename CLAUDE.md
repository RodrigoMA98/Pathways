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

## Skeleton first, real data later

We build the whole app with **dummy data first**, then replace dummy data with real data one table at a time.

Dummy data rules:
- Every seeded row has `source` set to `"DUMMY"` and `as_of` set to today.
- If a page uses any dummy row, show a visible banner: "Sample data. Not real numbers yet."
- Unknown values are `nil`. The UI shows "Data coming soon". Never show NaN, never crash, never guess a number.
- Seed only: 3 careers, 3 cities, 2 education pathways per career, and the assumptions below.
- Seeds live in `db/seeds.rb` and must be safe to run twice (use `find_or_create_by`).

Dummy careers: Registered Nurse, Electrician, Software Developer.
Dummy cities: Chicago IL, Atlanta GA, Austin TX.

## Data model (keep it this small for now)

| Table | Columns |
|---|---|
| `careers` | name, category, plain_description, p10, median, p90 (national annual wages), source, as_of |
| `cities` | name, state, rent_1br_monthly, state_income_tax_rate, source, as_of |
| `education_pathways` | career_id, name, credential, typical_years, total_cost, source, as_of |
| `assumptions` | key, value, min, max, source, as_of |

Do **not** create `users`, `scenarios`, or saved profiles. The student's choices live in the URL params only.

Added later, only when I ask: a table for local metro wages (career + city), housing metrics for rent vs buy.

Starting `assumptions`: savings_rate 0.15 (min 0.05, max 0.30), safety_net_months 3 (min 3, max 6), loan_rate 0.0652, loan_years 10.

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

Student loan: M = L x r x (1+r)^n / ((1+r)^n - 1), where L = amount borrowed, r = monthly rate (annual rate / 12), n = number of monthly payments. If the rate is 0, M = L / n.

Safety net: monthly savings = savings_rate x gross / 12. Monthly spending = monthly take-home - monthly savings (include the loan payment in spending). Target = months x monthly spending. Time to build = target / monthly savings. Warn if monthly savings is more than money left after rent.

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
7. **Safety net (nurse, 15%, 3 months):** monthly savings about 1,219, monthly spending about 4,833, about 11.9 months to build.

If code gives a different answer, find out why. Do not force the numbers to match.

## Build order

Do these in order, one per request. Stop after each.

1. [ ] **Orient.** Read the repo (Gemfile, README, config, `spec/`, `app/javascript`, `db/`). Confirm the stack above, which CSS framework is used, integer ids or UUIDs, and whether any unwanted gems (Ahoy, Blazer, Skylight, Rollbar) are present. Check that `bin/dev` and `bundle exec rspec` run. Change nothing.
2. [ ] **Schema and dummy seeds.** Migrations, models, validations, seeds. Show me `schema.rb`.
3. [ ] **Skeleton pages.** Layout, nav, home page with career and city dropdowns, and a results page that just prints the dummy numbers. No tax yet.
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
