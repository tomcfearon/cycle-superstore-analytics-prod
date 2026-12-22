CREATE VIEW [int].[vw_int_dim_service_type]
AS
/*
    Static service type dimension, moved unchanged from the retired dbo.[50 - Service Type] semantic view.
    The facts' service_type_key points here; update the VALUES list if categories change.
*/
SELECT service_type_key, service_category, sort_order
FROM (VALUES
--   key   category             sort
    ( 1,  'Brand Bike',        1),
    ( 2,  'Customer Bike',     2),
    ( 3,  'Fork',              3),
    ( 4,  'No Data',           6),
    ( 5,  'Pedal',             5),
    ( 6,  'Wheel',             4)
) AS t (service_type_key, service_category, sort_order);
