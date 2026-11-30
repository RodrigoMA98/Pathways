# Pathways

## Tooling

This app was generated from a Rails application template and includes:

- RSpec + FactoryBot
- StandardRB
- Herb
- bundler-audit
- Bullet
- Solid Queue
- AnnotateRb
- Dotenv
- SimpleCov (coverage)
- Shoulda Matchers
- Faker
- Rails ERD
- Render.com deployment files (`render.yaml`, `bin/render-build.sh`)

## Requirements

- Ruby 3.4.9 (see `.ruby-version`)
- PostgreSQL
- Node.js (see `.node-version`)
- Yarn

## Setup

1. Clone the repository
2. Install dependencies:
   ```bash
   bundle install
   yarn install
   ```

3. Setup database:
   ```bash
   bin/rails db:prepare
   bin/rails db:seed
   ```

4. Copy environment variables:
   ```bash
   cp .env.example .env
   ```
   Edit `.env` with your configuration

## Development

Start the development server:
```bash
bin/dev
```

## Testing

Run the test suite:
```bash
bundle exec rspec
```
With coverage:
```bash
COVERAGE=true bundle exec rspec
```


## Code Quality

Ruby linting:
```bash
bundle exec standardrb
bundle exec standardrb --fix
```

Gemfile ordering:
```bash
bundle exec rubocop --only Bundler/OrderedGems Gemfile
bundle exec rubocop -A --only Bundler/OrderedGems Gemfile
```

HTML+ERB analysis:
```bash
bundle exec herb analyze .
bundle exec herb parse app/views/path/to/file.html.erb
```

Security scanning:
```bash
bin/bundler-audit check --update
bundle exec brakeman --no-pager
```

## Performance & N+1 Prevention

This app is configured to detect N+1 queries in development and test.

### Bullet (Detection)
- Detects N+1 queries and suggests fixes in development and test
- Logs to server console and displays in HTML footer
- Unused eager loading detection is disabled (enable it in Bullet config if you want it)
- View N+1 warnings in:
  - Browser footer (development only)
  - Rails server log
  - Browser console

### Goldiloader (Prevention)
Not included. Enable it in the template options if you want automatic N+1 prevention.

## Background Jobs

This app uses Solid Queue (Rails 8 default) for background job processing.

In development, `bin/dev` also starts a Solid Queue worker (see `Procfile.dev`).

## Documentation

- Generate ERD: `bundle exec erd`
- Annotate models: `bundle exec annotaterb models`

## Entity Relationship Diagram

![Entity Relationship Diagram](erd.png)

## Deployment to Render.com

This app is configured for easy deployment to Render.com.
**See `RENDER_DEPLOYMENT.md` for a complete deployment checklist.**

### Configuration Summary

| Setting | Value |
|---------|-------|
| Tier | Free tier (512MB RAM, WEB_CONCURRENCY=0 for single-process threaded mode) |
| Database | Supabase (external, no 90-day expiration) |
| Background Jobs | Puma plugin (runs in web process, simpler setup) |
| Domain | No custom domain configured (uses .onrender.com subdomain) |

### Quick Deploy

1. Create a Supabase project at https://supabase.com
2. Push your code to GitHub
3. Connect your repository to Render
4. Render will automatically detect the `render.yaml` blueprint
5. Set environment variables in the Render dashboard:
   - `RAILS_MASTER_KEY` - from `config/master.key`
   - `DATABASE_URL` - from Supabase (Settings → Database → URI)


### What's Configured

- **Build script**: `bin/render-build.sh` handles dependencies and assets
- **Migrations**: Run via `preDeployCommand` (after build, before start)
- **Database**: Supabase PostgreSQL (configure `DATABASE_URL` manually)
- **Health checks**: Rails 8's `/up` endpoint for monitoring
- **Environment**: `NODE_ENV=production` for optimized builds

Learn more: [Render Rails Deployment Guide](https://render.com/docs/deploy-rails)

