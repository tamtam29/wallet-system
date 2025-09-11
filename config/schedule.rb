# Use this file to easily define all of your cron jobs.
#
# It's helpful, but not entirely necessary to understand cron before proceeding.
# http://en.wikipedia.org/wiki/Cron

# Learn more: http://github.com/javan/whenever

# Set environment path and output
env :PATH, ENV['PATH']
set :output, "#{path}/log/cron.log"

# Balance Reconciliation - Single Daily Job

# Run balance reconciliation once daily at 2 AM
every 1.day, at: '2:00 am' do
  runner "BalanceReconciliationJob.perform_later"
end

# Clean up old log files - monthly on 1st at 4 AM
every '0 4 1 * *' do
  command "find #{path}/log -name '*.log' -mtime +30 -delete"
end

# Development environment - once every 2 hours for testing
if @environment == 'development'
  every 2.hours do
    runner "BalanceReconciliationJob.perform_later"
  end
end
