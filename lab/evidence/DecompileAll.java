// Ghidra script: writes every function of the program Ghidra analysed as decompiled C, in address order, to the file named
// by its first argument, each headed "// ==== <name> @ <address>". It reads the analysed program only; nothing is run.
// For a native plugin whose code a card reads step by step (where objdump's instructions alone are too long to follow).
// Evaluated: objdump -d shows the same instructions but no control flow; radare2 isn't in the lab. Used with Ghidra
// 11.4.2 (ghidra_11.4.2_PUBLIC_20250826.zip, SHA-256 795a02076af16257bd6f3f4736c4fc152ce9ff1f95df35cd47e2adc086e037a6):
//   analyzeHeadless <project dir> p -import <file> -scriptPath lab/evidence -postScript DecompileAll.java <out.c> -deleteProject
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.Function;
import java.io.PrintWriter;

public class DecompileAll extends GhidraScript {
    @Override
    public void run() throws Exception {
        DecompInterface d = new DecompInterface();
        d.openProgram(currentProgram);
        try (PrintWriter out = new PrintWriter(getScriptArgs()[0], "UTF-8")) {
            for (Function f : currentProgram.getFunctionManager().getFunctions(true)) {
                DecompileResults r = d.decompileFunction(f, 120, monitor);
                out.println("// ==== " + f.getName() + " @ " + f.getEntryPoint());
                out.println(r.decompileCompleted() ? r.getDecompiledFunction().getC() : "// (not decompiled: " + r.getErrorMessage() + ")");
            }
        }
        d.dispose();
    }
}
