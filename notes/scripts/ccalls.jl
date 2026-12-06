# cglobal resolves a symbol's address without calling it.
for s in (:jl_module_usings, :jl_module_names, :jl_gf_invoke_lookup_worlds, :jl_gf_invoke_lookup, :jl_matching_methods,
          :jl_module_exports_p, :jl_module_public_p, :jl_is_binding_deprecated, :jl_get_module_of_binding, :jl_first_image_replacement_world)
    ok = try; eval(:(cglobal($(QuoteNode(s))))); true; catch; false; end
    println(rpad(s, 34), ok ? "present" : "MISSING")
end
