import psycopg2
import display

HOST = "localhost"
USER = "postgres"
PASSWORD = "REDACTED"
DATABASE = "postgres"
conn = psycopg2.connect("host=%s dbname=%s user=%s password=%s" % (HOST, DATABASE, USER, PASSWORD))
login = '1'
while login != '0':
  login = input("Entrez le login de l'étudiant recherché (entrez 0 pour sortir) : ")  
  display.display(conn, login)
conn.close()
