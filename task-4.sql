USE MASTER
GO

CREATE OR ALTER PROCEDURE dbo.usp_RestoreDatabaseFromBackup
    @BackupFilePath  NVARCHAR(512),
    @NewDBName       NVARCHAR(128),
    @TargetFilesDir  NVARCHAR(512)
AS
BEGIN
    SET NOCOUNT ON;

    IF RIGHT(@TargetFilesDir, 1) <> '\'
        SET @TargetFilesDir = @TargetFilesDir + '\';

    DECLARE @QuotedBackupPath NVARCHAR(516) = QUOTENAME(@BackupFilePath, '''');

    -- Проверка существования файла (добавлена)
    DECLARE @FileExists INT;
    EXEC master.dbo.xp_fileexist @BackupFilePath, @FileExists OUT;
    IF @FileExists = 0
    BEGIN
        RAISERROR('Файл бэкапа не найден: %s', 16, 1, @BackupFilePath);
        RETURN;
    END

    CREATE TABLE #FileList (
        LogicalName  NVARCHAR(128), PhysicalName NVARCHAR(260), Type CHAR(1),
        FileGroupName NVARCHAR(128), Size NUMERIC(20,0), MaxSize NUMERIC(20,0),
        FileId BIGINT, CreateLSN NUMERIC(25,0), DropLSN NUMERIC(25,0),
        UniqueId UNIQUEIDENTIFIER, ReadOnlyLSN NUMERIC(25,0), ReadWriteLSN NUMERIC(25,0),
        BackupSizeInBytes BIGINT, SourceBlockSize INT, FileGroupId INT,
        LogGroupGuid UNIQUEIDENTIFIER, DifferentialBaseLsn NUMERIC(25,0),
        DifferentialBaseGuid UNIQUEIDENTIFIER, IsReadOnly BIT, IsPresent BIT,
        TDEThumbprint VARBINARY(32), SnapshotUrl NVARCHAR(360)
    );

    BEGIN TRY
        DECLARE @SqlList NVARCHAR(MAX) = 'RESTORE FILELISTONLY FROM DISK = ' + @QuotedBackupPath;
        INSERT INTO #FileList EXEC sp_executesql @SqlList;

        IF NOT EXISTS (SELECT 1 FROM #FileList WHERE Type = 'D')
            RAISERROR('В бэкапе отсутствуют файлы данных.', 16, 1);
        IF NOT EXISTS (SELECT 1 FROM #FileList WHERE Type = 'L')
            RAISERROR('В бэкапе отсутствует журнал транзакций.', 16, 1);

        DECLARE @MoveClause NVARCHAR(MAX) = '';
        SELECT @MoveClause = STRING_AGG(
            'MOVE ''' + LogicalName + ''' TO ''' +
            @TargetFilesDir + @NewDBName +
            CASE Type
                WHEN 'D' THEN '.mdf'
                WHEN 'L' THEN '_log.ldf'
                ELSE '_' + LogicalName + '.ndf'
            END + '''',
            ', '
        )
        FROM #FileList;

        IF EXISTS (SELECT name FROM sys.databases WHERE name = @NewDBName)
        BEGIN
            DECLARE @SqlSingle NVARCHAR(MAX) = 'ALTER DATABASE ' + QUOTENAME(@NewDBName) + ' SET SINGLE_USER WITH ROLLBACK IMMEDIATE;';
            EXEC sp_executesql @SqlSingle;
        END

        DECLARE @SqlRestore NVARCHAR(MAX) = 'RESTORE DATABASE ' + QUOTENAME(@NewDBName) +
            ' FROM DISK = ' + @QuotedBackupPath +
            ' WITH ' + @MoveClause + ', REPLACE, STATS = 10;';
        EXEC sp_executesql @SqlRestore;

        IF EXISTS (SELECT name FROM sys.databases WHERE name = @NewDBName)
        BEGIN
            IF DATABASEPROPERTYEX(@NewDBName, 'UserAccess') <> 'MULTI_USER'
            BEGIN
                DECLARE @SqlMulti NVARCHAR(MAX) = 'ALTER DATABASE ' + QUOTENAME(@NewDBName) + ' SET MULTI_USER;';
                EXEC sp_executesql @SqlMulti;
            END
        END

        PRINT 'База данных ' + @NewDBName + ' успешно восстановлена.';
    END TRY
    BEGIN CATCH
        -- Возвращаем многопользовательский режим при ошибке
        IF EXISTS (SELECT name FROM sys.databases WHERE name = @NewDBName)
        BEGIN
            IF DATABASEPROPERTYEX(@NewDBName, 'UserAccess') = 'SINGLE_USER'
            BEGIN
                DECLARE @SqlRecover NVARCHAR(MAX) = 'ALTER DATABASE ' + QUOTENAME(@NewDBName) + ' SET MULTI_USER;';
                EXEC sp_executesql @SqlRecover;
            END
        END
        DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@ErrMsg, 16, 1);
    END CATCH
END
GO




BACKUP DATABASE [User_Actions] 
TO DISK = 'D:\User_Actions_backup.bak' 
WITH FORMAT, INIT, 
NAME = 'Полный бэкап';