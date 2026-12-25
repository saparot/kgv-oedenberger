-- Exact row counts, to compare the dump, the local and the Coolify database.
SELECT 'news' AS `table`, COUNT(*) AS `rows` FROM `news`
UNION ALL SELECT 'executive', COUNT(*) FROM `executive`
UNION ALL SELECT 'download_file', COUNT(*) FROM `download_file`
UNION ALL SELECT 'user', COUNT(*) FROM `user`
UNION ALL SELECT 'playground', COUNT(*) FROM `playground`
UNION ALL SELECT 'doctrine_migration_versions', COUNT(*) FROM `doctrine_migration_versions`;
