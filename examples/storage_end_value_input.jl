using Pkg
# Activate the local environment including EnergyModelsInputs, HiGHS, PrettyTables
Pkg.activate(@__DIR__)
# Use dev version if run as part of tests
haskey(ENV, "EMX_TEST") && Pkg.develop(path = joinpath(@__DIR__, ".."))
# Install the dependencies.
Pkg.instantiate()

# Import the required packages
using DataFrames
using EnergyModelsBase
using EnergyModelsInputs
using EnergyModelsRecedingHorizon
using HiGHS
using JuMP
using PrettyTables
using TimeStruct

const EMRH = EnergyModelsRecedingHorizon

"""
    generate_storage_end_value_input_example_data()

Generate the data for the future value example of `storage_end_value.jl` from the input
files in the folder `data/storage_end_value/Default`. The case file `case.yml` contains an
electricity source, an electricity sink, and a storage with initial data. The source and
the sink represent buying from and selling to a market. The storage level at the end of an
optimization horizon is valued through the two `StorageValueCuts` of the top-level key
`future_values`. The cuts at the time 0 are read from CSV files in the folder `stor_cuts`,
while the cuts at the time 24 are given in the case file.

The 12 operational periods have a varying duration. The receding horizon problem considers
an optimization horizon of 8 h of which 4 h are implemented.
"""
function generate_storage_end_value_input_example_data()
    @info "Generate case data from input files - Future value calculations"

    # Variables for the individual entries of the time structure
    # The 12 operational periods of the full problem have a varying length
    op_duration = [1, 2, 1, 4, 1, 3, 1, 3, 1, 2, 1, 4]
    operational_periods = SimpleTimes(op_duration)

    # Creation of the time structure
    T = TwoLevel(1, sum(op_duration), operational_periods)

    # Read the resources, the model type, the nodes, the links, and the future values from
    # the input files
    datafolder = joinpath(@__DIR__, "data", "storage_end_value")
    case, model = setup_case(datafolder, RecHorOperationalModel, T, BaseCase("case"))

    # Add the horizons to the case
    # The horizon consists of 8 h in the optimization horizon of which 4 h are implemented
    case.misc[:horizons] = DurationHorizons([duration(t) for t ∈ T], 8, 4)
    return case, model
end

# Generate the case and model data
case, model = generate_storage_end_value_input_example_data()

# Run the model without the receding horizon framework, but with the future value
optimizer = optimizer_with_attributes(HiGHS.Optimizer, MOI.Silent() => true)
m = run_model(case, model, optimizer)
res_full = EMRH.get_results_df(m)

# Run the model with the receding horizon framework and the future value
res_emrh = run_model_rh(case, model, optimizer)

"""
    process_storage_end_value_input_results(res_full, res_emrh, case)

Function for processing the results to be represented in a table afterwards.
"""
function process_storage_end_value_input_results(res_full, res_emrh, case)
    # Extract the nodes from the case through their ids
    𝒩 = get_nodes(case)
    src = match_node("source_el", 𝒩)
    snk = match_node("demand_el", 𝒩)
    stor = match_node("storage", 𝒩)

    # Extract the data from the full results
    buy_full = filter(r -> r.x1 == src, res_full[:cap_use])
    sell_full = filter(r -> r.x1 == snk, res_full[:cap_use])
    lvl_full = filter(r -> r.x1 == stor, res_full[:stor_level])

    # Extract the data from the receding horizon results
    buy_emrh = filter(r -> r.x1 == src, res_emrh[:cap_use])
    sell_emrh = filter(r -> r.x1 == snk, res_emrh[:cap_use])
    lvl_emrh = filter(r -> r.x1 == stor, res_emrh[:stor_level])

    # Combine both into single data frames
    buy = innerjoin(buy_full, buy_emrh, on = [:x1, :x2]; makeunique = true)
    select!(buy, :x2 => (x -> repr.(x)) => :Period, :y => :full, :y_1 => :RH)
    sell = innerjoin(sell_full, sell_emrh, on = [:x1, :x2]; makeunique = true)
    select!(sell, :x2 => (x -> repr.(x)) => :Period, :y => :full, :y_1 => :RH)
    lvl = innerjoin(lvl_full, lvl_emrh, on = [:x1, :x2]; makeunique = true)
    select!(lvl, :x2 => (x -> repr.(x)) => :Period, :y => :full, :y_1 => :RH)
    return buy, sell, lvl
end

# Extract the individual data frames for the analysis
buy, sell, lvl = process_storage_end_value_input_results(res_full, res_emrh, case)

@info(
    "Buying from the market:\n" *
    "The full problem (with the future value) and the receding horizon problem (solved 6\n" *
    "times, each with the future value) buy the same amount of electricity."
)
pretty_table(buy)

@info(
    "Selling to the market:\n" *
    "Both problems sell the same amount of electricity, as the future value of the stored\n" *
    "electricity at the end of each optimization horizon replaces the missing periods."
)
pretty_table(sell)

@info(
    "Storage level:\n" *
    "The storage levels of both problems are the same in all periods."
)
pretty_table(lvl)
