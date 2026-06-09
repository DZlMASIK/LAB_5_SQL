from sqlalchemy.orm import Session
from sqlalchemy import Column, Date, Integer, String, Time, create_engine, text
from sqlalchemy.orm import DeclarativeBase
from secret import adress, dbname

database_url = (
    f"mssql+pyodbc://{adress}/{dbname}"
    "?driver=ODBC+Driver+17+for+SQL+Server"
    "&trusted_connection=yes"
    "&Encrypt=No"
    "&TrustServerCertificate=yes"
    "&PersistSecurityInfo=no"
    "&Pooling=no"
    "&MultipleActiveResultSets=no"
)

shard_engine_1  = create_engine(database_url)
shard_engine_2  = create_engine(database_url)
shard_engine_3  = create_engine(database_url)
shard_engine_4  = create_engine(database_url)
shard_engine_5  = create_engine(database_url)
shard_engine_6  = create_engine(database_url)
shard_engine_7  = create_engine(database_url)
shard_engine_8  = create_engine(database_url)
shard_engine_9  = create_engine(database_url)
shard_engine_10 = create_engine(database_url)
shard_engine_11 = create_engine(database_url)
shard_engine_12 = create_engine(database_url)


class Base(DeclarativeBase):
    pass

class LogEntry(Base):
    __tablename__ = "Logs"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String, nullable=False)
    user_action = Column(String, nullable=False)
    action_date = Column(Date, nullable=False)
    action_time = Column(Time, nullable=False)
    action_result = Column(String, nullable=False)

Base.metadata.create_all(bind=shard_engine_1)
Base.metadata.create_all(bind=shard_engine_2)
Base.metadata.create_all(bind=shard_engine_3)
Base.metadata.create_all(bind=shard_engine_4)
Base.metadata.create_all(bind=shard_engine_5)
Base.metadata.create_all(bind=shard_engine_6)
Base.metadata.create_all(bind=shard_engine_7)
Base.metadata.create_all(bind=shard_engine_8)
Base.metadata.create_all(bind=shard_engine_9)
Base.metadata.create_all(bind=shard_engine_10)
Base.metadata.create_all(bind=shard_engine_11)
Base.metadata.create_all(bind=shard_engine_12)

def insert_into_shard(db_engine, log_record: LogEntry):
    with Session(autoflush=False, bind=db_engine) as session:
        session.add(log_record)
        session.commit()

def send_to_shard(log_record: LogEntry, current_shard: int):
    match current_shard:
        case 0:
            insert_into_shard(db_engine=shard_engine_1, log_record=log_record)
            print("bd1")
        case 1:
            insert_into_shard(db_engine=shard_engine_2, log_record=log_record)
            print("bd2")
        case 2:
            insert_into_shard(db_engine=shard_engine_3, log_record=log_record)
            print("bd3")
        case 3:
            insert_into_shard(db_engine=shard_engine_4, log_record=log_record)
            print("bd4")
        case 4:
            insert_into_shard(db_engine=shard_engine_5, log_record=log_record)
            print("bd5")
        case 5:
            insert_into_shard(db_engine=shard_engine_6, log_record=log_record)
            print("bd6")
        case 6:
            insert_into_shard(db_engine=shard_engine_7, log_record=log_record)
            print("bd7")
        case 7:
            insert_into_shard(db_engine=shard_engine_8, log_record=log_record)
            print("bd8")
        case 8:
            insert_into_shard(db_engine=shard_engine_9, log_record=log_record)
            print("bd9")
        case 9:
            insert_into_shard(db_engine=shard_engine_10, log_record=log_record)
            print("bd10")
        case 10:
            insert_into_shard(db_engine=shard_engine_11, log_record=log_record)
            print("bd11")
        case 11:
            insert_into_shard(db_engine=shard_engine_12, log_record=log_record)
            print("bd12")
    return (current_shard + 1) % 12


def main():
    log_entry = LogEntry(
        username="asd",
        user_action="DELETE",
        action_date="2025-01-01",
        action_time="00:00:00",
        action_result="OK"
    )
    shard_index = 0
    for _ in range(12):
        shard_index = send_to_shard(log_record=log_entry, current_shard=shard_index)

if __name__ == "__main__":
    main()