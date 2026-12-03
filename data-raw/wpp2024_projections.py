# Extracts the UN WPP 2024 medium-variant projections for 2024-2030 into data-raw/wpp2024_projections_2024_2030.csv (gzipped afterwards),
# in the units of PREVAIL's UN_WPP_* tables. Run from the package root with the four WPP 2024 CSV files
# (population.un.org/wpp, "CSV format") in a folder given as the first argument:
#   WPP2024_PopulationBySingleAgeSex_Medium_2024-2100.csv.gz (thousands, 1 July)
#   WPP2024_DeathsBySingleAgeSex_Medium_2024-2100.csv.gz (thousands)
#   WPP2024_Fertility_by_Age1.csv.gz (births per 1,000 women, medium variant rows)
#   WPP2024_Demographic_Indicators_Medium.csv.gz (CNMR, net migrants per 1,000 population)
# Output columns: table (population_total, population_female, mortality, fertility, migration), iso3, year, age, value.
import csv, gzip, os, sys

src = sys.argv[1]
years = {str(y) for y in range(2024, 2031)}
out = csv.writer(open("data-raw/wpp2024_projections_2024_2030.csv", "w", newline=""))
out.writerow(["table", "iso3", "year", "age", "value"])


def rows(name):
    with gzip.open(os.path.join(src, name), "rt", encoding="utf-8-sig") as f:
        for r in csv.DictReader(f):
            if r["ISO3_code"] and r["Time"] in years and r.get("Variant", "Medium") == "Medium":
                yield r


for r in rows("WPP2024_PopulationBySingleAgeSex_Medium_2024-2100.csv.gz"):
    out.writerow(["population_total", r["ISO3_code"], r["Time"], r["AgeGrpStart"], r["PopTotal"]])
    out.writerow(["population_female", r["ISO3_code"], r["Time"], r["AgeGrpStart"], r["PopFemale"]])
for r in rows("WPP2024_DeathsBySingleAgeSex_Medium_2024-2100.csv.gz"):
    out.writerow(["mortality", r["ISO3_code"], r["Time"], r["AgeGrpStart"], r["DeathTotal"]])
for r in rows("WPP2024_Fertility_by_Age1.csv.gz"):
    out.writerow(["fertility", r["ISO3_code"], r["Time"], r["AgeGrpStart"], r["ASFR"]])
for r in rows("WPP2024_Demographic_Indicators_Medium.csv.gz"):
    out.writerow(["migration", r["ISO3_code"], r["Time"], "", r["CNMR"]])
