-- Role-playing copy of marts.dim_employee for the semantic model's 48 - Engineer (44 - Employee reads dim_employee).
-- Direct Lake cannot map two model tables to one warehouse table, so the second role gets its own table.
-- Same columns as dim_employee; loaded from it by marts.usp_load_dim_engineer. Change both together.
CREATE TABLE [marts].[dim_engineer](
	[employee_key] [int] NULL,
	[customer_code] [varchar](255) NULL,
	[employee_name] [varchar](100) NULL,
	[is_active] [bit] NULL,
	[is_engineer] [bit] NULL,
	[start_date] [date] NULL,
	[bonus] [float] NULL,
	[bonus_from_collections] [float] NULL,
	[employee_reference_number] [varchar](50) NULL,
	[main_position] [varchar](100) NULL
)
GO
