# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is an Elixir library for integrating with the QuickBooks Online API. It provides OAuth 2.0 authentication, comprehensive entity management, and data transformation utilities for QuickBooks operations.

## Development Commands

```bash
# Install dependencies
mix deps.get

# Run tests
mix test

# Run specific test file
mix test test/path/to/test_file.exs

# Format code
mix format

# Compile project
mix compile

# Interactive shell with project loaded
iex -S mix
```

## Architecture Overview

### Core Structure
- **API Layer** (`lib/quickbooks/api.ex`): Main interface for QuickBooks operations
- **HTTP Clients**: 
  - `Client` (`lib/quickbooks/client.ex`): General QuickBooks API requests
  - `AuthClient` (`lib/quickbooks/auth_client.ex`): OAuth 2.0 authentication flow
- **Data Layer**: Ecto-based entities in `lib/quickbooks/` (Company, CompanyToken, etc.)
- **Utilities**: 
  - `ApiEncoders` (`lib/quickbooks/api_encoders.ex`): Transform Elixir data to QB API format
  - `ApiParsers` (`lib/quickbooks/api_parsers.ex`): Parse QB API responses to Elixir structs
  - `MapUtilities` (`lib/quickbooks/map_utilities.ex`): Data transformation helpers

### Multi-tenant Design
The library is designed for multi-tenant applications:
- Each company has separate OAuth tokens via `CompanyToken` entity
- API operations require company context through tokens
- Sandbox and production environments supported via base URLs

### Authentication Flow
1. OAuth 2.0 authorization URL generation via `AuthClient.authorization_url/1`
2. Token exchange using authorization codes
3. Token refresh handling for expired access tokens
4. Token storage in `CompanyToken` entities

### Entity Management
QuickBooks entities are modeled as Ecto schemas with:
- Comprehensive field mappings matching QB API structure
- Validation rules and constraints
- Relationship definitions where applicable

### Data Transformation Pipeline
1. **Encoding**: `ApiEncoders` converts Elixir structs to QB API format
2. **HTTP**: `Client` handles requests with proper authentication
3. **Parsing**: `ApiParsers` transforms QB responses back to Elixir structs
4. **Utilities**: `MapUtilities` provides common data manipulation functions

## Key Implementation Patterns

### Error Handling
- Uses Tesla middleware for HTTP error handling
- Custom error responses for authentication failures
- Structured error returns from API operations

### Configuration
- Environment-based configuration for sandbox vs production
- OAuth credentials configured via application config
- Base URLs and API versions configurable

### Testing Strategy
- Test files mirror lib structure in `test/` directory
- Uses ExUnit testing framework
- Mock HTTP responses for reliable testing

## Important Files

- `mix.exs`: Project configuration and dependencies
- `lib/quickbooks.ex`: Main module and application entry point
- `config/config.exs`: Application configuration
- `test/test_helper.exs`: Test environment setup