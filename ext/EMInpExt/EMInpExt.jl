module EMInpExt

using EnergyModelsBase
using EnergyModelsRecedingHorizon
using EnergyModelsInputs
using EnergyModelsInputs:
    AbstractCaseData, AbstractElementDesc, EXTDATA_MAP, map_type, match_node
using TimeStruct

using CSV
using DataFrames

const EMB = EnergyModelsBase
const EMRH = EnergyModelsRecedingHorizon
const EMInp = EnergyModelsInputs

include("datastructures.jl")
include(joinpath("add_functions", "data.jl"))
include(joinpath("add_functions", "future_values.jl"))
include("functions.jl")

const FUTURE_VALUE_MAP = Dict{String,Any}()

function __init__()
    EXTDATA_MAP["InitialData"] = InitData
    EXTDATA_MAP["TransInitialData"] = TransInitData
    EMInp.STORAGEBEHAVIOR_MAP["RecedingAccumulating"] = RecedingAccumulating

    FUTURE_VALUE_MAP["TypeFutureValue"] = TypeFutureValue
    FUTURE_VALUE_MAP["StorageValueCuts"] = StorageValueCuts

    EMInp.ELEMENTDESC_MAP["future_values"] = FutureValueDesc
end

end
