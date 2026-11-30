# Render.com Deployment Checklist for Pathways

## Before First Deploy

- [ ] Push code to GitHub/GitLab
- [ ] Create Render account at https://render.com
- [ ] Create Supabase account and project at https://supabase.com
- [ ] Get your database connection string (see Supabase Setup below)
- [ ] Connect your repository to Render (Render will auto-detect render.yaml)

## Environment Variables (set in Render Dashboard)

The following must be set manually in the Render Dashboard:

- [ ] `RAILS_MASTER_KEY` - Copy the contents of `config/master.key`
      (This file is gitignored for security - you must copy it manually)
- [ ] `DATABASE_URL` - Your Supabase connection string (see below)

## After Deploy

- [ ] Verify health check passes at `/up`
- [ ] Check service logs for any errors
- [ ] Test your application functionality

## Supabase Database Setup

### 1. Create a Supabase Project

1. Go to https://supabase.com and sign in
2. Click "New Project"
3. Choose a name, password, and region (pick one close to your Render region)
4. Wait for the project to be created (~2 minutes)

### 2. Get Your Connection String

1. In your Supabase project, go to **Settings** → **Database**
2. Scroll to **Connection string** section
3. Select **URI** tab
4. Copy the connection string (it looks like):
   ```
   postgresql://postgres.[project-ref]:[password]@aws-0-[region].pooler.supabase.com:6543/postgres
   ```

### 3. Choose the Right Connection Mode

Supabase offers two connection modes:

| Mode | Port | Best For |
|------|------|----------|
| **Transaction** (recommended) | 6543 | Web apps, Rails |
| Session | 5432 | Long-running connections |

**Use Transaction mode (port 6543)** for Rails applications.

### 4. Add to Render Dashboard

1. In Render, go to your web service → **Environment**
2. Add `DATABASE_URL` with your Supabase connection string
3. Replace `[YOUR-PASSWORD]` with your database password
4. If you have a worker service, add the same `DATABASE_URL` there

### Important Notes

- **Password**: Use the password you set when creating the Supabase project
- **SSL**: Supabase requires SSL, which Rails handles automatically
- **Free Tier**: Supabase free tier includes 500MB storage, no expiration
- **Pooling**: Transaction pooler is already configured in the connection string

## Configuration Summary

| Setting | Value |
|---------|-------|
| Tier | Free |
| Database | Supabase (external) |
| WEB_CONCURRENCY | 0 (single process, threaded - optimized for 512MB) |
| Background Jobs | Puma plugin (in web process) |


## Useful Commands

```bash
# View logs
render logs --service pathways-web

# SSH into service (paid plans only)
render ssh --service pathways-web

# Restart service
render restart --service pathways-web
```

## Troubleshooting

### Build Failures
- Check that all gems install correctly
- Verify Node.js version compatibility
- Check asset compilation logs

### Migration Failures
- Migrations run in preDeployCommand (after build, before start)
- Check DATABASE_URL is correctly set
- Verify database is accessible from web service

### Memory Issues (Free Tier)
- Free tier has 512MB RAM limit
- WEB_CONCURRENCY=0 uses single process with threads
- Monitor memory usage in Render dashboard
- Consider upgrading to paid tier for production workloads

## Documentation

- [Render Rails Deployment Guide](https://render.com/docs/deploy-rails)
- [Render Blueprint Spec](https://render.com/docs/blueprint-spec)
- [Custom Domains on Render](https://render.com/docs/custom-domains)
