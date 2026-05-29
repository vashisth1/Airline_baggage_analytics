@echo off

REM Environment setup for Data Vault dbt project (Windows)
REM This script sets up environment variables required for dbt to connect to Snowflake

REM Snowflake Connection Details
set DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT=your_snowflake_account
set DBT_ENV_SECRET_USER=your_email@company.com
set DBT_ENV_SECRET_ROLE=DEV_ROLE
set DBT_ENV_SECRET_PRIVATE_KEY_PATH=%USERPROFILE%\.ssh\snowflake_key.p8
set DBT_ENV_SECRET_PRIVATE_KEY_PASSPHRASE=your_key_passphrase
set DBT_ENV_WAREHOUSE=DEV_WH
set DBT_ENV_DATABASE=DEV_DB
set DBT_ENV_AUTHENTICATOR=snowflake

REM dbt Configuration
set DBT_PROFILES_DIR=%USERPROFILE%\.dbt
set DBT_THREADS=5

REM Raw and Enterprise Databases (used in dbt vars)
set RAW_DATABASE=RAW_DB
set ENTERPRISE_DATABASE=ENTERPRISE_DB

echo Environment variables set for Data Vault dbt project
echo Account: %DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT%
echo User: %DBT_ENV_SECRET_USER%
echo Warehouse: %DBT_ENV_WAREHOUSE%
echo Database: %DBT_ENV_DATABASE%
