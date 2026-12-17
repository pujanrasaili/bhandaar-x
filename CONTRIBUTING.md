
# Contributing to BhandaarX

BhandaarX is a mobile inventory and business management application designed for small and medium-sized businesses in Nepal.

We welcome constructive feedback, bug reports and proposed improvements.

## Technology Stack

- Mobile: Flutter and Dart
- Backend: Node.js and Express
- Database: PostgreSQL and Prisma
- Version control: Git and GitHub
- Continuous integration: GitHub Actions

## Development Workflow

1. Read the README and existing project documentation.
2. Discuss significant changes through GitHub Issues.
3. Create a dedicated branch from the latest main branch.
4. Implement focused, maintainable changes.
5. Run relevant tests before committing.
6. Submit a pull request for review.
7. Address review feedback before merging.

## Branch Naming

- feat/feature-name
- fix/issue-description
- docs/documentation-name
- refactor/component-name
- test/test-description

## Commit Messages

Use clear and meaningful commit messages.

Examples:

- feat: add customer payment history
- fix: prevent duplicate sales submissions
- docs: update installation instructions
- test: add stock validation tests

## Coding Standards

- Follow existing project architecture and naming conventions.
- Keep business logic separate from presentation logic.
- Use reusable Flutter widgets where appropriate.
- Validate requests on the backend.
- Maintain shop-level data isolation and role-based permissions.
- Handle loading states, errors and invalid inputs consistently.

## Testing

For mobile changes, run:

    flutter pub get
    flutter analyze
    flutter test

For backend changes, install dependencies using npm ci
and run the relevant checks documented in the README.

Use a dedicated test database when testing transactions
or destructive operations.

## Pull Requests

Each pull request should include:

- A clear description of the changes.
- Related issue references, where applicable.
- Testing performed and results.
- Screenshots for visual changes.
- Known limitations or outstanding concerns.

Changes should be reviewed by another maintainer before merging.

## Security

Never commit credentials, environment files, access tokens
or real customer information.

Report security vulnerabilities privately according to
the SECURITY.md policy.

## Attribution

Contributors should use their own GitHub accounts and
accurately acknowledge individual and collaborative work.

## Project Direction

Major architectural changes and feature proposals should
be discussed with the project maintainers before implementation.
