import sys
import json
import boto3
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.conf import SparkConf
from pyspark.sql.functions import col, explode, row_number, desc

# --- CONFIGURAÇÃO ---
# ATENÇÃO: Confirme se o bucket e database estão corretos
BUCKET_NAME = "wsas-medallion-poc-901207488135-us-east-1" 
CONFIG_KEY = "config/etl_rules.json"
DATABASE_NAME = "medallion_poc" 
WAREHOUSE_PATH = f"s3://{BUCKET_NAME}/silver/"

# --- CONFIGURAÇÃO SPARK + ICEBERG ---
conf = SparkConf() \
    .set("spark.sql.extensions", "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions") \
    .set("spark.sql.catalog.glue_catalog", "org.apache.iceberg.spark.SparkCatalog") \
    .set("spark.sql.catalog.glue_catalog.warehouse", WAREHOUSE_PATH) \
    .set("spark.sql.catalog.glue_catalog.catalog-impl", "org.apache.iceberg.aws.glue.GlueCatalog") \
    .set("spark.sql.catalog.glue_catalog.io-impl", "org.apache.iceberg.aws.s3.S3FileIO")

sc = SparkContext(conf=conf)
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
args = getResolvedOptions(sys.argv, ['JOB_NAME'])
job.init(args['JOB_NAME'], args)

def load_config(bucket, key):
    s3 = boto3.client('s3')
    obj = s3.get_object(Bucket=bucket, Key=key)
    return json.loads(obj['Body'].read().decode('utf-8'))

try:
    rules_list = load_config(BUCKET_NAME, CONFIG_KEY)
    
    for rule in rules_list:
        print(f"--- Processando (Iceberg): {rule['source_name']} ---")
        
        # 1. Leitura
        format_options = {"multiline": rule.get("multiline", False)} if rule['format'] == 'json' else {"separator": ",", "withHeader": True}
        
        try:
            dyf = glueContext.create_dynamic_frame.from_options(
                connection_type="s3",
                connection_options={"paths": [rule['input_path']], "recurse": True},
                format=rule['format'],
                format_options=format_options,
                transformation_ctx=rule['source_name']
            )
            if dyf.count() == 0: 
                print("Sem dados novos.")
                continue
            df = dyf.toDF()
        except Exception as e:
            print(f"Pasta vazia ou erro de leitura: {str(e)}")
            continue

        # 2. Transformações
        if rule.get('explode_field') and (rule['explode_field'] in df.columns or "." in rule['explode_field']):
            df = df.select(explode(col(rule['explode_field'])).alias("col"))
        
        df_transformed = df.selectExpr(*rule['mappings'])

        # Deduplicação Lógica (Batch atual)
        dedup_rule = rule.get('deduplication', {})
        if dedup_rule.get('enabled'):
            from pyspark.sql.window import Window
            window_spec = Window.partitionBy(*dedup_rule['keys']).orderBy(desc(dedup_rule['order_by_desc']))
            df_transformed = df_transformed.withColumn("rn", row_number().over(window_spec)).filter(col("rn") == 1).drop("rn")

        # --- 3. ESCRITA NO FORMATO ICEBERG (CORRIGIDO) ---
        target_table = rule.get("target_table", "default_table")
        
        # O nome deve incluir o catálogo configurado: glue_catalog.database.tabela
        full_table_name = f"glue_catalog.{DATABASE_NAME}.{target_table}"
        
        print(f"Gravando (Create/Append) na tabela Iceberg: {full_table_name}")
        
        # CORREÇÃO: Usamos saveAsTable com mode("append").
        # Se a tabela não existir, ele cria. Se existir, ele anexa.
        (df_transformed.write
            .format("iceberg")
            .mode("append")
            .saveAsTable(full_table_name)
        )

    job.commit()

except Exception as e:
    print(f"ERRO FATAL: {str(e)}")
    raise e