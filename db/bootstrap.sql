-- books role bootstrap
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'books') THEN
    CREATE ROLE books LOGIN;
  END IF;
END
$$;

ALTER ROLE books WITH REPLICATION;
