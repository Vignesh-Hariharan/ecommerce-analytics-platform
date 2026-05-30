with products as (
    select * from {{ ref('stg_olist__products') }}
)

select
    product_id,
    category_name,
    category_name_pt,
    weight_g,
    length_cm,
    height_cm,
    width_cm,
    photos_qty
from products
