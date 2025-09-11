-- Create databases
CREATE DATABASE IF NOT EXISTS wallet_system_development;
CREATE DATABASE IF NOT EXISTS wallet_system_test;

-- Grant all privileges to wallet_user on both databases
GRANT ALL PRIVILEGES ON wallet_system_development.* TO 'wallet_user'@'%';
GRANT ALL PRIVILEGES ON wallet_system_test.* TO 'wallet_user'@'%';

-- Flush privileges
FLUSH PRIVILEGES;
