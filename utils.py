import re

def clean_columns(df):
    def clean(name):
        name = re.sub(r"[ ,;{}()\n\t=]+", "_", name.strip())
        return name.strip("_").lower()
    return df.toDF(*[clean(c) for c in df.columns])