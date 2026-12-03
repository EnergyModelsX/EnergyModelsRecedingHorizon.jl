"""
    struct FutureValueDesc <: AbstractElementDesc

Element description of the future values of a case. It requires the creation of `Node`s.

## Fields
- **`fut_val::Dict{Any,Any}`** is the dictionary of the future values of the case, with
  the id of a future value as key and its data as value.
"""
struct FutureValueDesc <: AbstractElementDesc
    fut_val::Dict{Any,Any}
end

EMInp.requires(::Type{FutureValueDesc}) = (EMB.Node,)

EMInp.element_order(::Type{FutureValueDesc}) = 30

EMRH.get_future_value(case_desc::FutureValueDesc) = case_desc.fut_val
function EMRH.get_future_value(case_desc::EMInp.ElementCaseDesc)
    desc = EMInp.get_element_desc(case_desc, FutureValueDesc)
    return isnothing(desc) ? Dict() : get_future_value(desc)
end
EMRH.get_future_value(casedata::AbstractCaseData) =
    get_future_value(EMInp.case_desc(casedata))
