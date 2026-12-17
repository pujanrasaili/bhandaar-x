
# Security Policy

## Supported Versions

BhandaarX is currently under active development. Security fixes are prioritised for the latest version available on the main branch.

| Version | Security Support |
| --- | --- |
| Latest main branch | Supported on a best-effort basis |
| Previous development versions | Not actively maintained |

## Reporting a Vulnerability

If you discover a security vulnerability in BhandaarX, please report it privately through GitHub Security Advisories.

Do not disclose sensitive security findings through public issues or discussions.

Please include:

- A description of the vulnerability.
- The affected component or version.
- Steps to reproduce the issue.
- Potential security impact.
- Supporting evidence with sensitive information removed.

## Security Scope

Security reports may include issues related to:

- Authentication and authorisation.
- Role-based access control.
- Shop-level data isolation.
- API and database security.
- Session and token management.
- File and image uploads.
- Exposure of sensitive information.
- Transaction and inventory data integrity.

## Responsible Disclosure

Please allow the maintainers reasonable time to investigate and address reported vulnerabilities before publicly disclosing them.

Security reports are reviewed on a best-effort basis.

Only perform security testing in environments where you have permission.

## Development and Deployment

Never commit environment files, passwords, API keys, access tokens or database credentials to the repository.

Production deployments should use HTTPS, secure credential management and appropriately restricted database access.
