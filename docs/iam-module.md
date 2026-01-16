# IAM Module функциональности (Admin/Owner/Member)

## Overview
This document describes the Identity & Access Management (IAM) model implemented in Sparrow Expenses and intended to be reusable for other projects. It defines roles, authentication, session handling, folio (workspace) membership, permissions, and key API flows. The model separates **system-level admin** access from **workspace-level ownership/membership**.

Terminology used below:
- **Folio**: A workspace/portfolio of financial data (transactions, categories, accounts, budgets, etc.).
- **User**: A person with login credentials.
- **Membership**: A link between a user and a folio with a role (OWNER or MEMBER).

---

## Roles

### System Roles (User.role)
- **ADMIN**
  - System-wide support role.
  - Accesses only the Admin portal.
  - Cannot create or join folios.
  - Not visible to Owners/Members inside the product.

- **OWNER** (default for normal users)
  - Normal user role at the system layer.
  - Role in product is derived from folio membership, not User.role.

- **MEMBER**
  - Normal user role at the system layer.
  - Role in product is derived from folio membership, not User.role.

### Folio Roles (Membership.role)
- **OWNER**
  - Full access to folio data.
  - Can manage metadata, budgets, and accounts.
  - Can invite/remove members and transfer ownership.

- **MEMBER**
  - Can view and create transactions and goals.
  - Cannot edit metadata, budgets, or manage members.

---

## Access Model Summary

| Area | Admin | Folio Owner | Folio Member |
|------|-------|-------------|--------------|
| Admin portal | ✅ Yes | ❌ No | ❌ No |
| Product UI (dashboard, ledger, etc.) | ❌ No | ✅ Yes | ✅ Yes |
| Metadata settings (categories, currency) | ❌ No | ✅ Yes | ❌ No |
| Budgets | ❌ No | ✅ Yes | ❌ No |
| Accounts | ❌ No | ✅ Yes | ❌ No |
| Transactions (income/expense/investment/ledger) | ❌ No | ✅ Yes | ✅ Yes |
| Member management | ❌ No | ✅ Yes | ❌ No |
| Create new folio | ❌ No | ✅ Yes (if no owner folio yet) | ✅ Yes (creates new owner folio) |

---

## Authentication & Session

### Login
- Credentials: email + password.
- If credentials are valid and user is active, a session is created and stored as a secure cookie.
- Sessions expire after a fixed TTL (currently 14 days).

### Session Cookie
- Cookie name: `sparrow_session`.
- HTTP-only, sameSite=lax, secure in production.

### Session User Resolution
- Session token is used to fetch the user.
- If user is inactive or session expired, access is denied.

---

## Folio Model

### Data Model (Simplified)
- **User**
  - system role: ADMIN / OWNER / MEMBER
  - can have multiple folio memberships

- **Folio**
  - workspace data container
  - has multiple memberships

- **FolioMembership**
  - userId + folioId
  - role: OWNER / MEMBER

- **UserSettings**
  - includes `activeFolioId`
  - persisted per user

### Active Folio
- On login, `activeFolioId` is resolved from settings.
- If missing or invalid, the system falls back to:
  1. First OWNER membership
  2. Otherwise first membership
- UI and APIs always read/write within the active folio context.

---

## Critical Flows

### 1) Owner Registration
1. User submits name/email/password on “Create user”.
2. System creates:
   - User (role: OWNER)
   - Folio
   - Membership (role: OWNER)
   - UserSettings (activeFolioId = new folio)
3. Session is created and user is logged in.

### 2) Member Invitation (Owner)
1. Owner submits member email (+ optional name/password).
2. If user exists:
   - Must not be ADMIN.
   - Add membership to folio as MEMBER.
3. If user does not exist:
   - Create user with role MEMBER.
   - Create membership as MEMBER.
   - Create user settings (activeFolioId = folio).

### 3) Ownership Transfer
1. Owner selects a member and changes role to OWNER.
2. System updates all memberships in that folio to MEMBER.
3. Promotes the target member to OWNER.
4. Current owner becomes MEMBER.

### 4) Switching Folios
1. User selects a folio in profile switcher.
2. Server validates membership.
3. Updates user settings `activeFolioId`.
4. UI reloads and all data is scoped to the new folio.

### 5) Admin Access
- Admins cannot log into the main product UI.
- `/api/auth/me` returns `isAdmin=true` and `activeFolio=null`.
- Frontend redirects admin to `/admin`.

---

## API Security Rules (Summary)

### Admin-only APIs
- `/api/users`
- `/api/users/:id`
- `/api/admin/*`

### Folio-scoped APIs
All data APIs are scoped to active folio:
- `/api/expenses`
- `/api/income`
- `/api/investments`
- `/api/ledger`
- `/api/accounts`
- `/api/budgets`
- `/api/metadata`
- `/api/metadata/categories`
- `/api/vendor-payments`
- `/api/goals`
- `/api/imports`
- `/api/transfers`
- `/api/remittances`

### Owner-only Actions
- Metadata updates
- Budget updates
- Account create/update/delete
- Member management

---

## UI Behavior

### Dashboard / App
- Role shown in UI = folio membership role.
- Admin is never shown as a role to end users.
- Members can see all folio data but cannot update metadata/budgets/accounts.

### Profile Panel
- Shows active folio and role.
- Includes folio switcher.
- Owners can create a new folio.
- Owners can manage members (invite, transfer ownership, remove).

### Admin Portal
- Only Admins can access.
- Admins manage system users (admins only).
- No access to folio data.

---

## Suggested Extension Points (for other projects)

### 1) Multi-Owner Support
- Allow multiple OWNER memberships per folio if business requires shared ownership.

### 2) Invitation Flow with Tokens
- Instead of password input, generate invite tokens emailed to members.

### 3) Auditing
- Add audit log for:
  - Ownership transfers
  - Member additions/removals
  - Admin account changes

### 4) Permissions Matrix
- Add granular permissions (read-only member, billing manager, etc.).

### 5) Admin Impersonation (Optional)
- Admin can view folio data in read-only mode if compliance allows.

---

## Implementation Checklist (Portable)

- [ ] Separate system role (ADMIN) from workspace role (OWNER/MEMBER).
- [ ] Enforce role checks at API layer.
- [ ] Enforce folio scoping in every query.
- [ ] Implement active folio selection in user settings.
- [ ] Build owner-only member management UI.
- [ ] Ensure admin cannot access product UI or join folios.
- [ ] Add audit logging for sensitive actions.

---

## File References (Sparrow Expenses)

- `src/lib/auth.ts` — sessions, password hashing
- `src/lib/folio.ts` — active folio resolution + role checks
- `src/app/api/auth/*` — login/owner registration
- `src/app/api/folios/*` — folio switching + member management
- `src/app/page.tsx` — profile + membership UI
- `src/app/admin/page.tsx` — admin portal

