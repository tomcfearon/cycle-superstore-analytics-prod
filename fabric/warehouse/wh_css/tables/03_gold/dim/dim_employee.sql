-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_employee](
	[employee_key] [int] NULL,
	[customer_code] [varchar](255) NULL,
	[employee_name] [varchar](100) NULL,
	[is_active] [bit] NULL,
	[is_engineer] [bit] NULL,
	[start_date] [date] NULL,
	[bonus] [float] NULL,
	[bonus_from_collections] [float] NULL,
	[employee_reference_number] [varchar](50) NULL,
	[main_position] [varchar](100) NULL -- shown on the model's Employee and Engineer tables (Direct Lake reads this table, not the view); appended last
)
GO
