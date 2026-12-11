CREATE TABLE [stg].[bom] (
    [ComponentProductID] VARCHAR (8000) NULL,
    [ParentProductID]    VARCHAR (8000) NULL,
    [QuantityPerUnit]    INT            NULL,
    [ScenarioVersion]    VARCHAR (8000) NULL,
    [UnitOfMeasure]      VARCHAR (8000) NULL,
    [ValidFrom]          DATE           NULL,
    [ValidTo]            DATE           NULL
);


GO