CREATE   PROCEDURE [meta].[sp_LogEvent]
    @EventType             VARCHAR(20),            -- 'RUN_START', 'RUN_END', 'TABLE_LOAD'
    @ExecutionID           VARCHAR(36),            -- @pipeline().RunId
    @PipelineName          VARCHAR(100)  = NULL,
    @TargetSchema          VARCHAR(50)   = NULL,
    @TargetTable           VARCHAR(100)  = NULL,
    @LoadType              VARCHAR(20)   = NULL,
    @RowsAffected          BIGINT        = NULL,
    @StartTime             DATETIME2(6)  = NULL,
    @EndTime               DATETIME2(6)  = NULL,
    @Status                VARCHAR(20)   = NULL,   -- 'RUNNING', 'SUCCESS', 'FAILED'
    @ErrorMessage          VARCHAR(MAX)  = NULL,
    @UpdateIngestionColumn BIT           = 0
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME2(6) = SYSUTCDATETIME();
    DECLARE @EffectiveStart DATETIME2(6) = COALESCE(@StartTime, @Now);
    DECLARE @EffectiveEnd   DATETIME2(6) = COALESCE(@EndTime, @Now);

    IF @EventType = 'RUN_START'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM [meta].[ExecutionRun] WHERE [ExecutionID] = @ExecutionID)
        BEGIN
            INSERT INTO [meta].[ExecutionRun] ([ExecutionID], [PipelineName], [Status], [StartTime])
            VALUES (@ExecutionID, @PipelineName, COALESCE(@Status, 'RUNNING'), @EffectiveStart);
        END
    END
    ELSE IF @EventType = 'RUN_END'
    BEGIN
        UPDATE [meta].[ExecutionRun]
        SET
            [Status]       = COALESCE(@Status, 'SUCCESS'),
            [EndTime]      = @EffectiveEnd,
            [ErrorMessage] = @ErrorMessage
        WHERE [ExecutionID] = @ExecutionID;
    END
    ELSE IF @EventType = 'TABLE_LOAD'
    BEGIN
        DECLARE @FinalStatus VARCHAR(20) = COALESCE(@Status, 'SUCCESS');
        DECLARE @DurationSec DECIMAL(18,3) =
            CAST(DATEDIFF_BIG(MILLISECOND, @EffectiveStart, @EffectiveEnd) AS DECIMAL(18,3)) / 1000.0;

        IF @FinalStatus = 'SUCCESS' AND @UpdateIngestionColumn = 1
           AND @TargetSchema IS NOT NULL AND @TargetTable IS NOT NULL
        BEGIN
            DECLARE @SqlUpd NVARCHAR(MAX) =
                N'UPDATE ' + QUOTENAME(@TargetSchema) + N'.' + QUOTENAME(@TargetTable) +
                N' SET [IngestionDateTime] = @pEndTime WHERE [IngestionDateTime] IS NULL;';
            EXEC sp_executesql @SqlUpd, N'@pEndTime DATETIME2(6)', @pEndTime = @EffectiveEnd;
        END

        IF @RowsAffected IS NULL AND @FinalStatus = 'SUCCESS'
           AND @TargetSchema IS NOT NULL AND @TargetTable IS NOT NULL
        BEGIN
            DECLARE @SqlCnt NVARCHAR(MAX) =
                N'SELECT @pCnt = COUNT_BIG(1) FROM ' + QUOTENAME(@TargetSchema) + N'.' + QUOTENAME(@TargetTable) + N';';
            EXEC sp_executesql @SqlCnt, N'@pCnt BIGINT OUTPUT', @pCnt = @RowsAffected OUTPUT;
        END

        INSERT INTO [meta].[TableLoadLog]
        (
            [ExecutionID], [TargetSchema], [TargetTable], [LoadType],
            [RowsAffected], [StartTime], [EndTime], [DurationSeconds],
            [Status], [ErrorMessage], [CreatedEngineTime]
        )
        VALUES
        (
            @ExecutionID, @TargetSchema, @TargetTable, @LoadType,
            @RowsAffected, @EffectiveStart, @EffectiveEnd, @DurationSec,
            @FinalStatus, @ErrorMessage, @Now
        );
    END
END;

GO