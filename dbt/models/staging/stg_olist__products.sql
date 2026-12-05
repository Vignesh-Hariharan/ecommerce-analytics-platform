with source as (
    select * from {{ source('raw', 'products') }}
),

translation as (
    select * from {{ ref('product_category_translation') }}
)

select
    source.product_id,
    source.product_category_name                       as category_name_pt,
    coalesce(
        translation.product_category_name_english,
        source.product_category_name,
        'unknown'
    )                                                  as category_name,
    cast(source.product_weight_g as integer)           as weight_g,
    cast(source.product_length_cm as integer)          as length_cm,
    cast(source.product_height_cm as integer)          as height_cm,
    cast(source.product_width_cm as integer)           as width_cm,
    cast(source.product_photos_qty as integer)         as photos_qty
from source
left join translation
    on source.product_category_name = translation.product_category_name
