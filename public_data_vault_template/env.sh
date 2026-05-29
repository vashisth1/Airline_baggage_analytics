#!/bin/bash

# Environment setup for Data Vault dbt project
# This script sets up environment variables required for dbt to connect to Snowflake

# Snowflake Connection Details
export DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT="your_snowflake_account"
export DBT_ENV_SECRET_USER="your_email@company.com"
export DBT_ENV_SECRET_ROLE="DEV_ROLE"
export DBT_ENV_SECRET_PRIVATE_KEY_PATH="~/.ssh/snowflake_key.p8"
export DBT_ENV_SECRET_PRIVATE_KEY_PASSPHRASE="your_key_passphrase"
export DBT_ENV_WAREHOUSE="DEV_WH"
export DBT_ENV_DATABASE="DEV_DB"
export DBT_ENV_AUTHENTICATOR="snowflake"

# dbt Configuration
export DBT_PROFILES_DIR="~/.dbt"
export DBT_THREADS=5

# Raw and Enterprise Databases (used in dbt vars)
export RAW_DATABASE="RAW_DB"
export ENTERPRISE_DATABASE="ENTERPRISE_DB"

echo "Environment variables set for Data Vault dbt project"
echo "Account: $DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT"
echo "User: $DBT_ENV_SECRET_USER"
echo "Warehouse: $DBT_ENV_WAREHOUSE"
echo "Database: $DBT_ENV_DATABASE"
