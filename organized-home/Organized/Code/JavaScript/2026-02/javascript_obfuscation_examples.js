// REAL-WORLD JAVASCRIPT OBFUSCATION TECHNIQUES
// These are techniques actually used by attackers and developers

console.log("🔍 JavaScript Obfuscation Techniques - Real World Examples");

// 1. VARIABLE NAME OBFUSCATION (Common in minifiers)
let a = "secret_data"; 
let b = function(c) { return c.split("").reverse().join(""); };
console.log(b(a)); // Outputs: ata_dterces

// 2. STRING ENCODING (Base64 - Very Common)
let encoded = "U2FsdGVkX1+7aG5nQkN1c3RvbV9jb2RlX2hlcmU="; // "Custom_code_here" in base64
let decoded = atob(encoded);
console.log("Decoded:", decoded);

// 3. HEXADECIMAL ESCAPE SEQUENCES (Browser-compatible)
let hexObfuscated = "\x48\x65\x6c\x6c\x6f\x20\x57\x6f\x72\x6c\x64"; // "Hello World"
console.log(hexObfuscated);

// 4. UNICODE ESCAPE SEQUENCES (Real malware technique)
let unicodeHidden = "\u0048\u0065\u006c\u006c\u006f"; // "Hello"
console.log(unicodeHidden);

// 5. FUNCTION NAME OBFUSCATION WITH CLOSURES
(function(_0x5f7c,_0x3a){ // Obfuscated parameter names
    let _0x2f1a = _0x5f7c(); // Hidden function call
    while(!![]){ // !![] = true (infinite loop obfuscation)
        try{
            let _0x4b2d = -parseInt(_0x3a9b(0x1c3))/-0x1bb; // Complex math obfuscation
            if(_0x4b2d === _0x2f1a) break;
            else _0x2f1a['push'](_0x2f1a['shift']());
        }catch(_0x1f4e){_0x2f1a['push'](_0x2f1a['shift']());}
    }
}(_0x4e2a, _0x29c1)); // Array of obfuscated strings

function _0x4e2a(){ // Array constructor
    let _0x4e2aArray = ['push','shift','length'];
    _0x4e2a = function(){return _0x4e2aArray;};
    return _0x4e2a();
}

function _0x29c1(_0xd3c7){ // String lookup function
    let _0x29c1Array = ['\x48\x65\x6c\x6c\x6f\x20\x4f\x62\x66\x75\x73\x63\x61\x74\x69\x6f\x6e'];
    _0x29c1 = function(_0x29c1Param){
        return _0x29c1Array[_0x29c1Param];
    };
    return _0x29c1(_0xd3c7);
}

// 6. CONTROL FLOW OBFUSCATION (Real malware technique)
function obfuscatedLogic(flag) {
    // Instead of: if (flag) { return "yes"; } else { return "no"; }
    return flag ? "yes" : "no"; // Simple version
    
    // Obfuscated version would be:
    // return ["no","yes"][+flag]; // Array indexing obfuscation
    // or
    // return flag && "yes" || "no"; // Logical operator abuse
}

// 7. DEAD CODE INSERTION (Common obfuscator technique)
function calculate(x) {
    let result = x * 2;
    // Dead code - never executed but confuses analysis
    if (false) {
        console.log("This never runs");
        let unused = Math.random();
        unused += 1;
    }
    if (0) {
        let deadVariable = "wasted space";
        deadVariable = deadVariable.toUpperCase();
    }
    return result;
}

// 8. ARRAY-BASED STRING OBFUSCATION (Very Common in Malware)
let stringArray = [
    "document",
    "createElement", 
    "script",
    "src",
    "appendChild",
    "body"
];

function createScript(url) {
    // Instead of: document.createElement('script')
    // Obfuscated: window[stringArray[0]][stringArray[1]](stringArray[2])
    let script = window[stringArray[0]][stringArray[1]](stringArray[2]);
    script[stringArray[3]] = url;
    window[stringArray[0]][stringArray[5]][stringArray[4]](script);
}

// 9. PROPERTY NAME OBFUSCATION
let obj = {};
obj["\x64\x61\x74\x61"] = "hidden"; // "data" in hex
obj["\u0064\u0061\u0074\u0061"] = "also hidden"; // "data" in unicode
console.log(obj.data); // Access via normal property
console.log(obj["\x64\x61\x74\x61"]); // Access via obfuscated key

// 10. SELF-DEFENDING CODE (Advanced Obfuscation)
(function(){
    // This code tries to detect if it's being debugged
    let start = Date.now();
    debugger; // Forces debugger to stop here
    let end = Date.now();
    
    if (end - start > 100) { // If debugger was active
        // Self-destruct or redirect
        window.location.href = "about:blank";
    }
})();

// 11. ANTI-DEBUGGING TECHNIQUES
function antiDebug() {
    // Method 1: Infinite loop if debugger present
    let threshold = 100;
    let start = performance.now();
    for (let i = 0; i < 1000000; i++) {
        Math.sqrt(i); // Expensive operation
    }
    let end = performance.now();
    
    if (end - start > threshold) {
        console.clear();
        throw new Error("Debugger detected");
    }
    
    // Method 2: Override console methods
    let _log = console.log;
    console.log = function() {
        // Don't log if certain conditions met
        if (arguments[0] && arguments[0].includes("debug")) {
            return;
        }
        _log.apply(console, arguments);
    };
}

// 12. ENVIRONMENT-BASED OBFUSCATION
function detectEnvironment() {
    // Code behaves differently based on environment
    if (typeof window !== 'undefined') {
        // Browser environment
        return "browser";
    } else if (typeof process !== 'undefined') {
        // Node.js environment  
        return "node";
    } else {
        // Unknown environment - might be sandboxed
        throw new Error("Unsupported environment");
    }
}

console.log("Environment:", detectEnvironment());
console.log("This code demonstrates real-world obfuscation techniques used by both legitimate developers and malicious actors.");
