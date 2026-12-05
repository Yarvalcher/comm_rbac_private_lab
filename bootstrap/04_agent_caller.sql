-- Lesson 2.6: run once in Snowsight as ACCOUNTADMIN, after terraform apply.
-- By hand because provider 2.23 has no resource for a SERVICE_AGENT user.
-- Only the PUBLIC key goes here. Don't commit it filled in.

USE ROLE ACCOUNTADMIN;

CREATE USER IF NOT EXISTS SVC_AGENT_CALLER TYPE = SERVICE_AGENT;

ALTER USER SVC_AGENT_CALLER SET
  RSA_PUBLIC_KEY = '<contents of svc_agent_caller.pub, one line>'
  DEFAULT_ROLE = ANALYST_EU
  DEFAULT_WAREHOUSE = LAB_WH;

-- Both roles: the caller picks one per request (lesson 5.4).
GRANT ROLE ANALYST_EU TO USER SVC_AGENT_CALLER;
GRANT ROLE ANALYST_US TO USER SVC_AGENT_CALLER;

-- Check: type and RSA_PUBLIC_KEY_FP are set.
DESC USER SVC_AGENT_CALLER;
