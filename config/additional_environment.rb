Rails.application.configure do
  # Allow requests via Traefik reverse proxy (set TRAEFIK_HOST in .env).
  config.hosts << ENV["TRAEFIK_HOST"] if ENV["TRAEFIK_HOST"].present?
  config.hosts << "redmine:3000"
  config.hosts << "www.example.com" if Rails.env.test?

  # Disable automatic test schema maintenance — we manage the test DB manually
  # to avoid forking rake subprocesses (which OOM-kill in the constrained dev container).
  config.active_record.maintain_test_schema = false if Rails.env.test?
end
