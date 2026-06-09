#!/usr/bin/env python3

import psycopg2

try:
    conn = psycopg2.connect(
        host="localhost",
        database="gestion_projet",
        user="postgres",
        password="password"
    )

    cur = conn.cursor()

    cur.execute("""
        CREATE TABLE IF NOT EXISTS projets (
            id SERIAL PRIMARY KEY,
            nom VARCHAR(200)
        )
    """)

    cur.execute("""
        INSERT INTO projets(nom)
        VALUES ('Projet Test')
    """)

    conn.commit()

    print("Projet créé avec succès.")

except Exception as e:
    print(f"Erreur : {e}")

finally:
    if 'cur' in locals():
        cur.close()

    if 'conn' in locals():
        conn.close()