CREATE   PROCEDURE [meta].[sp_GetLoadControl]
    @LoadType VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [ID],
        [SourceSchema],
        [SourceTable],
        [TargetSchema],
        [TargetTable],
        [LoadType],
        [UpdateIngestionColumn]
    FROM [meta].[PipelineControl]
    WHERE [IsActive] = 1
      AND (@LoadType IS NULL OR [LoadType] = @LoadType)
    ORDER BY [ID];
END;

GO