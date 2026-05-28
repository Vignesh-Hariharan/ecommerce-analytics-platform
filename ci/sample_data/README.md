# CI sample data

A 2,000-order, referentially-consistent subset of the Olist Brazilian
E-Commerce dataset, used only so continuous integration can run the full dbt
build and tests without downloading the complete dataset.

The full dataset is not stored in this repository; it is fetched from Kaggle by
`ingest/load_raw.py` for local development.

Source: Olist Brazilian E-Commerce Public Dataset
(https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce),
licensed CC BY-NC-SA 4.0. This subset is redistributed for non-commercial use
under the same license, with attribution to Olist.
