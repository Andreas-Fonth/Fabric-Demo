CREATE TABLE [gold].[sales_pricing] (
    [product_id]     VARCHAR (8000)  NULL,
    [category]       VARCHAR (8000)  NULL,
    [model_name]     VARCHAR (8000)  NULL,
    [series]         VARCHAR (8000)  NULL,
    [frame_size]     VARCHAR (8000)  NULL,
    [color]          VARCHAR (8000)  NULL,
    [base_price_eur] DECIMAL (18, 2) NULL,
    [motor_assist]   VARCHAR (8000)  NULL,
    [stock_qty]      INT             NULL
);


GO