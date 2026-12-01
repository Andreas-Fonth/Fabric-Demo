CREATE TABLE [stg].[bom] (

	[ComponentProductID] varchar(8000) NULL, 
	[ParentProductID] varchar(8000) NULL, 
	[QuantityPerUnit] int NULL, 
	[ScenarioVersion] varchar(8000) NULL, 
	[UnitOfMeasure] varchar(8000) NULL, 
	[ValidFrom] date NULL, 
	[ValidTo] date NULL
);