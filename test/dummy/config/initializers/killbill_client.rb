# Defaults to the local Spring Boot backend (killbill springboot), which serves the
# Kill Bill-compatible API on port 7070 instead of the usual 8080.
KillBillClient.url = ENV['KILLBILL_URL'] || 'http://127.0.0.1:7070'
KillBillClient.read_timeout = (ENV['KILLBILL_READ_TIMEOUT'] || 60000).to_i
KillBillClient.connection_timeout = (ENV['KILLBILL_CONNECTION_TIMEOUT'] || 60000).to_i

# Single-tenant mode: matches the tenant killbill-springboot auto-seeds on startup
# (TenantBootstrapRunner, apiKey=bob/apiSecret=lazar by default). Setting these here makes
# Kaui.user_assigned_valid_tenant? (lib/kaui.rb) return true unconditionally, so
# TenantsController#index never falls through to "no tenant found -> redirect to
# new_admin_tenant_path" -- which is what was producing "You are not allowed to create
# tenants". For real multi-tenant deployments, remove these two lines (see README.md) and
# use the /admin_tenants screen / Kaui::AllowedUser instead.
KillBillClient.api_key = ENV['KILLBILL_API_KEY'] || 'bob'
KillBillClient.api_secret = ENV['KILLBILL_API_SECRET'] || 'lazar'
