# Fabric notebook source

# METADATA ********************

# META {
# META   "kernel_info": {
# META     "name": "synapse_pyspark"
# META   },
# META   "dependencies": {}
# META }

# CELL ********************

# 1. Nur Funktionen und Datentypen importieren (spark existiert bereits!)
from pyspark.sql import functions as F
from pyspark.sql.types import StructType, StructField, StringType, IntegerType, DoubleType

# 2. Explizites Schema definieren
schema = StructType([
    StructField("Produkt_ID", StringType(), True),
    StructField("Name", StringType(), True),
    StructField("Kategorie", StringType(), True),
    StructField("Preis", DoubleType(), True),
    StructField("Sonderpreis", DoubleType(), True),
    StructField("Bestand", IntegerType(), True),
    StructField("Status", StringType(), True)
])

# 3. Beispieldaten erstellen (nutzt direkt das globale 'spark'-Objekt)
daten = [
    ("P01", "  gaming laptop x1 ", "Elektronik", 1200.0, 999.0, 5, "Verfügbar"),
    ("P02", "Bürostuhl Ergonomic", "Möbel", 350.0, None, 0, "Verfügbar"),
    ("P03", "USB-C Kabel 2m", "Elektronik", 15.0, None, 2, "Knapp"),
    ("P04", "Schreibtisch Holz", "Möbel", 450.0, 399.0, 0, "Verfügbar"),
    ("P05", "Wireless Maus", "Elektronik", 45.0, None, 12, "Verfügbar")
]

df = spark.createDataFrame(data=daten, schema=schema)
display(df)

# 4. Werte gezielt überschreiben mit withColumn
df_aktualisiert = (df
    .withColumn("Name", F.initcap(F.trim(F.col("Name"))))
    .withColumn(
        "Status",
        F.when((F.col("Bestand") == 0) & (F.col("Kategorie") == "Möbel"), "Nachbestellung")
         .when(F.col("Bestand") == 0, "Ausverkauft")
         .otherwise(F.col("Status"))
    )
    .withColumn(
        "Preis",
        F.when(F.col("Sonderpreis").isNotNull(), F.col("Sonderpreis"))
         .otherwise(F.col("Preis"))
    )
    .withColumn(
        "Produkt_ID",
        F.regexp_replace(F.col("Produkt_ID"), "^P0", "ART-")
    )
)

# 5. Ausgabe in Fabric (display() ist in Fabric oft komfortabler als .show())
display(df_aktualisiert)


# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }
