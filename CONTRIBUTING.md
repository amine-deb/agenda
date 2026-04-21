# Contributing to Agenda

Thank you for your interest in contributing! This document provides guidelines and instructions for contributing to the Agenda project.

## Code of Conduct

- Be respectful and inclusive
- Provide constructive feedback
- Help others succeed
- Report issues responsibly

## Getting Started

### Fork & Clone

```bash
git clone https://github.com/YOUR_USERNAME/agenda.git
cd agenda
git remote add upstream https://github.com/yourusername/agenda.git
```

### Setup Development Environment

```bash
# Create a feature branch
git checkout -b feature/your-feature-name

# Install dependencies
cd backend && go mod download
cd ../frontend && npm install

# Start development
make setup
```

## Development Workflow

### Backend (Go)

1. **Write code** following Go conventions:
   - Use `golangci-lint` for linting
   - Follow `gofmt` for formatting
   - Add tests for new features

```bash
cd backend
go fmt ./...
golangci-lint run ./...
go test -v ./...
```

2. **Create database migrations** for schema changes:

```sql
-- backend/migrations/002_your_change.sql
-- Add your SQL statements here
```

3. **Update API documentation** in README.md if adding endpoints

### Frontend (React)

1. **Write TypeScript** with strict null checks:
   - No `any` types without justification
   - Use React hooks for state management
   - Keep components under 300 lines

2. **Component guidelines**:
   - Use functional components
   - Co-locate styles with components
   - Export only default component

```tsx
// Good
export function MyComponent() {
  return <div>...</div>;
}

// Not recommended
export const MyComponent = () => { ... };
```

3. **Testing** with React Testing Library:

```tsx
import { render, screen } from "@testing-library/react";
import { MyComponent } from "./MyComponent";

test("renders correctly", () => {
  render(<MyComponent />);
  expect(screen.getByText("...")).toBeInTheDocument();
});
```

## Commit Messages

Use clear, descriptive commit messages:

```
feat: add event recurrence support

- Implement weekly, monthly, yearly recurrence options
- Add recurrence_end_at field to events table
- Update Event model and migrations

Fixes #123
```

**Format**: `<type>: <subject>`

**Types**:
- `feat` - New feature
- `fix` - Bug fix
- `docs` - Documentation
- `style` - Code style (formatting, missing semicolons, etc)
- `refactor` - Code refactoring
- `perf` - Performance improvement
- `test` - Tests
- `chore` - Build/dependency updates

## Pull Request Process

1. **Update** your branch with latest upstream:
```bash
git fetch upstream
git rebase upstream/main
```

2. **Push** to your fork:
```bash
git push origin feature/your-feature-name
```

3. **Create PR** on GitHub with:
   - Clear title following commit message format
   - Description of changes
   - Screenshots if UI changes
   - Link to related issue (#123)

4. **CI checks** must pass:
   - All tests pass
   - Linting passes
   - Code coverage maintained

5. **Code review** - Address feedback promptly

6. **Squash & merge** when approved

## Testing Requirements

### Backend

```bash
# Run all tests
make backend-test

# With coverage
go test -cover ./...

# Integration tests
go test -tags=integration ./...
```

**Requirements**:
- Minimum 70% code coverage
- All edge cases tested
- Database operations mocked in unit tests

### Frontend

```bash
# Run tests
npm test

# With coverage
npm test -- --coverage
```

**Requirements**:
- User interactions tested
- Component renders correctly
- API calls mocked

## Code Style

### Go

- Follow [Effective Go](https://golang.org/doc/effective_go)
- Use `goimports` for imports
- Exported functions must have comments
- Keep lines under 100 characters where practical

### React/TypeScript

- Use Prettier for formatting (auto-run on save)
- Follow [Airbnb JavaScript Style Guide](https://github.com/airbnb/javascript)
- Use meaningful variable names
- Avoid deeply nested components

### Database

- Use snake_case for column names
- Create indexes for frequently queried columns
- Add comments for non-obvious fields
- Use soft deletes (deleted_at) instead of hard deletes

## Documentation

Update documentation for:
- New features → README.md features section
- New API endpoints → README.md API section
- Configuration changes → .env.example and README.md
- Deployment changes → DEPLOYMENT.md
- Architecture changes → Add diagram to README.md

## Issue Types

### Bug Reports

```
## Description
Brief description of the bug

## Steps to Reproduce
1. ...
2. ...

## Expected Behavior
What should happen

## Actual Behavior
What actually happens

## Environment
- OS: macOS/Linux/Windows
- Docker version: 
- Go version (if relevant):
- Node version (if relevant):

## Screenshots
If applicable
```

### Feature Requests

```
## Description
What would you like to do?

## Use Case
Why do you need this feature?

## Proposed Solution
How should this work?

## Alternatives
Other approaches you've considered
```

## Performance Considerations

When contributing, ensure:

- [ ] Queries are optimized with proper indexes
- [ ] API responses are paginated for large datasets
- [ ] Images and assets are optimized
- [ ] No N+1 queries
- [ ] Caching is leveraged (Memcached)
- [ ] Bundle size is minimized (frontend)

## Security Best Practices

- [ ] No secrets in code or commits
- [ ] SQL queries use parameterized statements
- [ ] User input is validated
- [ ] Authentication is required for sensitive endpoints
- [ ] CORS origins are restricted
- [ ] Sensitive logs are redacted

## Release Process

1. **Version bump** following [Semantic Versioning](https://semver.org/):
   - MAJOR: Breaking changes
   - MINOR: New features
   - PATCH: Bug fixes

2. **Update CHANGELOG.md** with changes

3. **Create git tag**:
```bash
git tag -a v1.2.3 -m "Release version 1.2.3"
git push origin v1.2.3
```

4. **Deploy** to production

## Questions?

- **Documentation**: Check README.md and DEPLOYMENT.md
- **Issues**: Search existing issues before opening new ones
- **Discussions**: Use GitHub Discussions for questions
- **Email**: support@example.com

---

**Thank you for contributing to Agenda! 🎉**
