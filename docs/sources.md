# Greek farm and beef benchmarks

Official data for Greece (`EL`), retrieved 13 December 2026. The crop figures are annual estimates for 2025. The beef prices are a weekly snapshot from 2026. Combining them is a simulation choice, not a single-year average.

## Crop yields — 2025

[Eurostat: crop production in EU standard humidity](https://doi.org/10.2908/APRO_CPSH1) · [Filtered API response for Greece](https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/apro_cpsh1?lang=en&geo=EL&crops=C1500&crops=R1000&crops=G3000&strucpro=YLD_HUMD_EU_T_HA&strucpro=HUMD_EU_PC&time=2025)

Eurostat flags all three yields (`YLD_HUMD_EU_T_HA`) as estimated (`e`). Multiply tonnes per hectare by 1,000 for kilograms per hectare. Moisture figures are EU reporting standards (`HUMD_EU_PC`), not measurements from a particular farm.

- **Grain maize and corn-cob-mix (`C1500`): 9.15 t/ha = 9,150 kg/ha** at 14% moisture. If feed is tracked as dry matter, this is 9,150 × 0.86 = 7,869 kg dry matter/ha.
- **Green maize (`G3000`): 12.24 t/ha = 12,240 kg dry matter/ha** at 0% standard moisture. This is not the weight of fresh silage.
- **Potatoes including seed potatoes (`R1000`): 25.00 t/ha = 25,000 kg/ha** of harvested potatoes, not finished fries.

**Model assumptions:** Use grain maize as the proxy for purchased or farm-grown feed grain. Eurostat does not isolate feed use in this series. Use green maize instead for whole-crop forage; do not credit both harvests to the same crop. Apply storage losses and potato sorting, peeling and cooking yields separately.

## Beef carcasses — 30 November to 6 December 2026

The [European Commission Agri-food Data Portal](https://agridata.ec.europa.eu/extensions/DataPortal/beef.html) reports weekly carcass prices separately from live animals and meat cuts. For Greece in week 49, divide each reported price by 100 to convert to euros per kilogram of carcass weight:

- [Adult male indicative price (`ACZURO`)](https://ec.europa.eu/agrifood/api/beef/prices?memberStateCodes=EL&productCodes=ACZURO&beginDate=30%2F11%2F2026&endDate=06%2F12%2F2026): **€581.43/100 kg = €5.8143/kg**.
- [Young bulls, class R3 (`AR3`)](https://ec.europa.eu/agrifood/api/beef/prices?memberStateCodes=EL&productCodes=AR3&beginDate=30%2F11%2F2026&endDate=06%2F12%2F2026): **€569.13/100 kg = €5.6913/kg**.

**Model assumptions:** Use the adult male indicator as a general carcass price proxy, or R3 for a specifically graded young bull. Neither is an all-cattle average or a quote for mince. Multiply by carcass kilograms, not live kilograms. A live-to-carcass dressing percentage, boneless meat recovery, allocation of value to other cuts and processing costs all require separate assumptions before pricing a patty.

The simulation divides €5.8143 by an assumed 70% meat recovery and adds
€1.49/kg for processing and transport (about €9.80/kg at the baseline).
Farm deliveries use 39% of live weight as saleable beef equivalent. These
are gameplay estimates. The model uses 135 g of meat and 210 g of raw
potato per order, with buns, toppings and packaging purchased as needed.

## Labour, tax and cash flow

- [Ministry of Labour](https://ypergasias.gov.gr/en/labour-relations/collective-employment-relations/minimum-wage/): the statutory monthly salary baseline from 1 April 2026 is €920 gross. The simulation budgets 25% above that, 14 salary equivalents annually and a modeled 21.8% employer burden, spread over 365 days. This is not a collective-agreement or overtime calculator.
- [AADE basic VAT rates](https://aade.gr/en/services-information/useful-guides/commencement-business-activity/basic-vat-rates): 13% restaurant food VAT for the modeled mainland burger-and-fries meal. Drinks are not sold. Net revenue is gross receipts divided by 1.13; the balance is reserved at sale.
- Rents, customer traffic, elasticity, staffing productivity, blended payment and delivery commissions (12.5% of net sales), crop costs, storage losses, herd growth, contracts, interest and expansion costs are scenario assumptions, not audited restaurant results. Rates stay fixed as the game calendar advances.
- Group profit expenses farm inputs directly. Purchased stock is expensed at weighted average cost on sale, consumption or spoilage; own output adds quantity without charging the input costs again. Branch results exclude shared expenses. Loan principal and capital expenditure affect cash but are not operating expenses.
