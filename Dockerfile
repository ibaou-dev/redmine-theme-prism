FROM redmine:6.1.1

USER root

# 1. Install build tools
# 2. Install gems
# 3. Fix permissions for the 'redmine' user
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    && gem cleanup psych \
    && bundle config set --local without 'test' \
    && bundle install \
    # Fix permissions for the bundle path and the redmine home directory
    && chown -R redmine:redmine /usr/local/bundle /home/redmine \
    && apt-get purge -y --auto-remove build-essential \
    && rm -rf /var/lib/apt/lists/*

USER redmine