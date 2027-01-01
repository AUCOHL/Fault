// Copyright (C) 2026 The American University in Cairo
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//         http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
import PythonKit

enum Yosys {
    static func synthesize(
        module: String,
        in files: [String],
        cutting: Bool = false,
        checkHierarchy: Bool = true,
        liberty libertyFile: String,
        blackboxing blackboxedModules: [String] = [],
        output: String,
        optimize: Bool = true
    ) {
        let ys = try! Python.attemptImport("pyosys.libyosys")
        let design = ys.Design()
        ys.Pass.call(design, ["read_liberty", "-lib", "-ignore_miss_func", "-setattr", "blackbox", libertyFile])
        if blackboxedModules.count > 0 {
            ys.Pass.call(design, ["read_verilog", "-sv", "-lib"] + blackboxedModules)
        }
        ys.Pass.call(design, ["read_verilog", "-sv"] + files)
        
        if checkHierarchy {
            ys.Pass.call(design, ["hierarchy", "-check", "-top", module])
        } else {
            ys.Pass.call(design, ["hierarchy", "-top", module])
        }
        
        ys.Pass.call(design, ["flatten"])

        for pass in ["proc", "fsm", "memory", "techmap", "flatten"] {
            ys.Pass.call(design, [pass])
            if optimize {
                ys.Pass.call(design, ["opt"])
            }
        }
        
        ys.Pass.call(design, ["dfflibmap", "-liberty", libertyFile])

        if cutting {
            ys.Pass.call(design, ["expose", "-cut", "-evert-dff"])
        }
        
        ys.Pass.call(design, ["abc", "-liberty", libertyFile])

        ys.Pass.call(design, ["splitnets"])

        ys.Pass.call(design, ["stat"])

        ys.Pass.call(design, ["opt_clean", "-purge"])
        
        ys.Pass.call(design, ["write_verilog", "-noexpr", "-nohex", "-nodec", "-defparam", "\(output)+attrs"])
        ys.Pass.call(design, ["write_verilog", "-noattr", "-noexpr", "-nohex", "-nodec", "-defparam", "\(output)"])
    }
}
