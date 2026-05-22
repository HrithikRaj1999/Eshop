# 103 — Security Review

Read AGENTS.md first and follow strictly.

## Feature
Whole-repo security review before launch.

## Sub-Feature / Component
Run `security-reviewer` agent + manual checklist + secret-scanner; remediate findings.

## Pre-requisites
- Completed: 99–102

## Implementation Steps
1. Run `security-reviewer` agent on entire repo: `Agent({ subagent_type: "security-reviewer", prompt: "Review the Eshop codebase for OWASP top 10, auth bypass, secret leakage, CSRF, XSS, SSRF, injection, broken access control" })`.
2. Run secret-scanner: `gitleaks detect --source . --no-banner`.
3. Manual checklist:
   - [ ] No service-role key in frontend bundle (`grep -r "service_role" frontend/dist`).
   - [ ] All Supabase tables have RLS enabled.
   - [ ] All Razorpay webhook handlers verify HMAC.
   - [ ] CSP header present in Pages Functions middleware.
   - [ ] CORS allowlist (no `*` in prod).
   - [ ] HTTPS enforced everywhere (HSTS).
   - [ ] No `eval`, `dangerouslySetInnerHTML` without sanitiser.
   - [ ] No SQL string concatenation (pgx parameterised everywhere).
   - [ ] No PII in logs (check zerolog usage; redact email/phone in log fields).
   - [ ] R2 buckets not publicly listable.
   - [ ] Secrets in per-box `/opt/eshop/.env` (not in source, cloud-init, or tfvars).
4. Remediate each finding; commit fixes referencing this prompt + the finding.
5. Re-run reviewer until clean.

## Files to Create / Modify
- `SECURITY.md` (responsible-disclosure policy)
- Any service files with findings.

## Testing
- **Manual**: security-reviewer agent returns clean report.

## Done When
- [ ] All CRITICAL + HIGH issues fixed.
- [ ] Secret scanner clean.
- [ ] Manual checklist 100%.
- [ ] `SECURITY.md` published.
- [ ] Repo ready for public launch.
