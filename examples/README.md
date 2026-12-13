# Running the examples

You have to add the package `EnergyModelsRecedingHorizon` to your current project in order to run the examples.
It is not necessary to add the other used packages, as the example is instantiating itself.
How to add packages is explained in the *[Quick start](https://energymodelsx.github.io/EnergyModelsRecedingHorizon.jl/stable/manual/quick-start/)* of the documentation.

You can run from the Julia REPL the following code:

```julia
# Import EnergyModelsRecedingHorizon
using EnergyModelsRecedingHorizon

# Get the path of the examples directory
exdir = joinpath(pkgdir(EnergyModelsRecedingHorizon), "examples")

# Include the following code into the Julia REPL to run the base example
include(joinpath(exdir, "base_example.jl"))

# Include the following code into the Julia REPL to run the example with areas
include(joinpath(exdir, "geography.jl"))

# Include the following code into the Julia REPL to run the example of a new initial data type
include(joinpath(exdir, "new_initial_data_type.jl"))

# Include the following code into the Julia REPL to run the example of a node with initial data
include(joinpath(exdir, "node_with_initial_data.jl"))

# Include the following code into the Julia REPL to run the future value example
include(joinpath(exdir, "storage_end_value.jl"))

# Include the following code into the Julia REPL to run the future value example with the
# case read from input files through EnergyModelsInputs
include(joinpath(exdir, "storage_end_value_input.jl"))
```
