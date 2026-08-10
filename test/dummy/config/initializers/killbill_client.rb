# Defaults to the local Spring Boot backend (killbill springboot), which serves the
# Kill Bill-compatible API on port 7070 instead of the usual 8080.
KillBillClient.url = ENV['KILLBILL_URL'] || 'http://127.0.0.1:7070'
KillBillClient.read_timeout = (ENV['KILLBILL_READ_TIMEOUT'] || 60000).to_i
KillBillClient.connection_timeout = (ENV['KILLBILL_CONNECTION_TIMEOUT'] || 60000).to_i
