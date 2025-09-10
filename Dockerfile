# syntax=docker/dockerfile:1
# check=error=true

# For a containerized dev environment, see Dev Containers: https://guides.rubyonrails.org/getting_started_with_devcontainer.html

# Make sure RUBY_VERSION matches the Ruby version in .ruby-version
ARG RUBY_VERSION=3.4.1
FROM docker.io/library/ruby:$RUBY_VERSION-slim

WORKDIR /rails

# Install base and development tools
RUN apt-get update -qq && \
        apt-get install --no-install-recommends -y \
            build-essential \
            libssl-dev \
            libyaml-dev \
            libgmp-dev \
            libreadline-dev \
            zlib1g-dev \
            default-libmysqlclient-dev \
            pkg-config \
            curl \
            default-mysql-client \
            libjemalloc2 \
            libvips \
            nano \
            less \
            nodejs \
            yarn \
        && rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Set development environment
ENV RAILS_ENV="development" \
    BUNDLE_PATH="/usr/local/bundle"

# Install gems
COPY Gemfile Gemfile.lock ./
RUN bundle install

# Copy app code
COPY . .

# Precompile bootsnap code for faster boot times (optional for dev)
RUN bundle exec bootsnap precompile app/ lib/

# Create a non-root user for development
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash && \
    chown -R rails:rails db log storage tmp
USER 1000:1000

# Expose Rails default development port
EXPOSE 3000

# Start Rails server in development mode
CMD ["./bin/rails", "server", "-b", "0.0.0.0"]
