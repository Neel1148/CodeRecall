"""Complete hierarchical Java curriculum (23 topics from Fundamentals to Advanced Java)."""

from __future__ import annotations

from .builder import build_language_from_specs


def build_java_language():
    return build_language_from_specs(
        language_id="java",
        name="Java",
        description="Strongly-typed, object-oriented language for backend services, Android, and enterprise systems.",
        subject_specs=[
            {
                "id": "core_basics",
                "title": "Core Java & Control Flow",
                "topics": [
                    {
                        "id": "fundamentals",
                        "title": "Fundamentals",
                        "difficulty": "beginner",
                        "subtopics": [
                            {
                                "id": "program_structure",
                                "title": "Program Entry Point",
                                "concepts": [
                                    {
                                        "slug": "main_method",
                                        "title": "Java Program Structure & main()",
                                        "difficulty": "beginner",
                                        "explanation": "Every standalone Java application starts execution inside a public static void main(String[] args) method enclosed in a class matching the file name.",
                                        "code": 'public class HelloWorld {\n    public static void main(String[] args) {\n        System.out.println("Hello, CodeRecall!");\n    }\n}',
                                        "expected_output": "Hello, CodeRecall!",
                                        "line_by_line": [
                                            "public class HelloWorld { — Declares a public class named HelloWorld.",
                                            "public static void main(String[] args) { — Entry point called by the JVM.",
                                            'System.out.println("Hello, CodeRecall!"); — Prints text with a newline.',
                                            "} — Closes main method and class.",
                                        ],
                                        "exercise_prompt": "Write a Java class named Greeting that prints 'Welcome to Java!'.",
                                        "starter_code": "public class Greeting {\n    public static void main(String[] args) {\n        // Print message here\n    }\n}",
                                        "solution": 'public class Greeting {\n    public static void main(String[] args) {\n        System.out.println("Welcome to Java!");\n    }\n}',
                                        "exercise_output": "Welcome to Java!",
                                        "real_world_application": "CLI tools, microservices, and backend bootloaders all start from a main entry point.",
                                        "related_concepts": ["java.variables.declaration"],
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "data_types",
                        "title": "Data Types",
                        "difficulty": "beginner",
                        "prerequisites": ["fundamentals"],
                        "subtopics": [
                            {
                                "id": "primitives",
                                "title": "Primitive Data Types",
                                "concepts": [
                                    {
                                        "slug": "primitive_types",
                                        "title": "int, double, boolean, char",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.fundamentals.main_method"],
                                        "explanation": "Java has 8 primitive types for storing raw values efficiently without object overhead: int for integers, double for decimals, boolean for true/false, and char for single characters.",
                                        "code": 'int age = 21;\ndouble gpa = 3.85;\nboolean isEnrolled = true;\nchar grade = \'A\';\nSystem.out.println(age + " " + gpa + " " + isEnrolled + " " + grade);',
                                        "expected_output": "21 3.85 true A",
                                        "line_by_line": [
                                            "int age = 21; — Stores a 32-bit signed integer.",
                                            "double gpa = 3.85; — Stores a 64-bit floating-point number.",
                                            "boolean isEnrolled = true; — Stores a true/false flag.",
                                            "char grade = 'A'; — Stores a single 16-bit Unicode character.",
                                            "System.out.println(...); — Concatenates and prints all values.",
                                        ],
                                        "exercise_prompt": "Declare an int named items = 5 and a double named price = 12.5, then print their product.",
                                        "starter_code": "int items = 5;\ndouble price = 12.5;\n// Print total",
                                        "solution": "int items = 5;\ndouble price = 12.5;\nSystem.out.println(items * price);",
                                        "exercise_output": "62.5",
                                        "real_world_application": "Financial calculators, sensor readings, and game state flags rely on exact primitive types.",
                                        "related_concepts": ["java.variables.declaration"],
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "variables",
                        "title": "Variables",
                        "difficulty": "beginner",
                        "prerequisites": ["data_types"],
                        "subtopics": [
                            {
                                "id": "declaration_scope",
                                "title": "Declaration & Constants",
                                "concepts": [
                                    {
                                        "slug": "declaration",
                                        "title": "Variables & final Constants",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.data_types.primitive_types"],
                                        "explanation": "Variables hold named values in memory. Prefixing a variable with final makes it a constant that cannot be reassigned.",
                                        "code": 'final double TAX_RATE = 0.08;\nint subtotal = 100;\nSystem.out.println(subtotal + subtotal * TAX_RATE);',
                                        "expected_output": "108.0",
                                        "line_by_line": [
                                            "final double TAX_RATE = 0.08; — Declares an immutable constant.",
                                            "int subtotal = 100; — Declares a mutable integer variable.",
                                            "System.out.println(...); — Computes and prints total with tax.",
                                        ],
                                        "exercise_prompt": "Create a final int MAX_USERS = 50 and an int activeUsers = 12, then print remaining seats.",
                                        "starter_code": "final int MAX_USERS = 50;\nint activeUsers = 12;\n// Print remaining",
                                        "solution": "final int MAX_USERS = 50;\nint activeUsers = 12;\nSystem.out.println(MAX_USERS - activeUsers);",
                                        "exercise_output": "38",
                                        "real_world_application": "Configuration limits, API timeouts, and tax rates are stored as final constants.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "operators",
                        "title": "Operators",
                        "difficulty": "beginner",
                        "prerequisites": ["variables"],
                        "subtopics": [
                            {
                                "id": "arithmetic_logical",
                                "title": "Arithmetic & Logical Operators",
                                "concepts": [
                                    {
                                        "slug": "arithmetic_logic",
                                        "title": "Arithmetic, Relational & Logical Operators",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.variables.declaration"],
                                        "explanation": "Operators perform math (+, -, *, /, %), comparisons (==, !=, <, >), and boolean logic (&&, ||, !).",
                                        "code": "int a = 10, b = 3;\nSystem.out.println(a % b);\nSystem.out.println(a > 5 && b < 5);",
                                        "expected_output": "1\ntrue",
                                        "line_by_line": [
                                            "int a = 10, b = 3; — Declares two integers.",
                                            "System.out.println(a % b); — Modulo gives remainder 1.",
                                            "System.out.println(a > 5 && b < 5); — Both conditions are true, outputs true.",
                                        ],
                                        "exercise_prompt": "Check if an integer n = 14 is even using the modulo (%) operator and print true/false.",
                                        "starter_code": "int n = 14;\n// Print true if even",
                                        "solution": "int n = 14;\nSystem.out.println(n % 2 == 0);",
                                        "exercise_output": "true",
                                        "real_world_application": "Pagination, permission checks, and input validation use relational and logical operators.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "conditions",
                        "title": "Conditions",
                        "difficulty": "beginner",
                        "prerequisites": ["operators"],
                        "subtopics": [
                            {
                                "id": "if_else_switch",
                                "title": "if-else & switch",
                                "concepts": [
                                    {
                                        "slug": "if_else",
                                        "title": "Conditional Branching",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.operators.arithmetic_logic"],
                                        "explanation": "if, else if, and else direct program flow based on boolean expressions.",
                                        "code": 'int score = 82;\nif (score >= 90) {\n    System.out.println("A");\n} else if (score >= 80) {\n    System.out.println("B");\n} else {\n    System.out.println("C");\n}',
                                        "expected_output": "B",
                                        "line_by_line": [
                                            "int score = 82; — Sets test score.",
                                            "if (score >= 90) — False, skips first branch.",
                                            "else if (score >= 80) — True, prints B.",
                                        ],
                                        "exercise_prompt": "Print 'Adult' if age >= 18 else 'Minor' for age = 16.",
                                        "starter_code": "int age = 16;\n// Write if-else",
                                        "solution": 'int age = 16;\nif (age >= 18) {\n    System.out.println("Adult");\n} else {\n    System.out.println("Minor");\n}',
                                        "exercise_output": "Minor",
                                        "real_world_application": "Role-based access control and feature flags.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "loops",
                        "title": "Loops",
                        "difficulty": "beginner",
                        "prerequisites": ["conditions"],
                        "subtopics": [
                            {
                                "id": "for_while",
                                "title": "for & while Loops",
                                "concepts": [
                                    {
                                        "slug": "for_loop",
                                        "title": "Iteration with for and while",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.conditions.if_else"],
                                        "explanation": "Loops repeat a block of code while a condition holds. Use for when the iteration count is known, and while when waiting for a condition.",
                                        "code": "int sum = 0;\nfor (int i = 1; i <= 4; i++) {\n    sum += i;\n}\nSystem.out.println(sum);",
                                        "expected_output": "10",
                                        "line_by_line": [
                                            "int sum = 0; — Initializes accumulator.",
                                            "for (int i = 1; i <= 4; i++) — Loops i from 1 to 4.",
                                            "sum += i; — Adds i to sum.",
                                            "System.out.println(sum); — Prints 10.",
                                        ],
                                        "exercise_prompt": "Use a for loop to print numbers 1 to 3 each on a new line.",
                                        "starter_code": "// Write for loop",
                                        "solution": "for (int i = 1; i <= 3; i++) {\n    System.out.println(i);\n}",
                                        "exercise_output": "1\n2\n3",
                                        "real_world_application": "Processing batches of database rows or retrying network calls.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "arrays",
                        "title": "Arrays",
                        "difficulty": "beginner",
                        "prerequisites": ["loops"],
                        "subtopics": [
                            {
                                "id": "single_dim",
                                "title": "Fixed-Size Arrays",
                                "concepts": [
                                    {
                                        "slug": "array_basics",
                                        "title": "Declaring & Traversing Arrays",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.loops.for_loop"],
                                        "explanation": "An array stores a fixed-size sequence of elements of the same type, indexed from 0.",
                                        "code": "int[] nums = {10, 20, 30};\nfor (int n : nums) {\n    System.out.println(n);\n}",
                                        "expected_output": "10\n20\n30",
                                        "line_by_line": [
                                            "int[] nums = {10, 20, 30}; — Creates a 3-element int array.",
                                            "for (int n : nums) — Enhanced for-each loop over elements.",
                                            "System.out.println(n); — Prints each element.",
                                        ],
                                        "exercise_prompt": "Create an array {2, 4, 6} and print the sum of its elements.",
                                        "starter_code": "int[] vals = {2, 4, 6};\n// Sum and print",
                                        "solution": "int[] vals = {2, 4, 6};\nint total = 0;\nfor (int v : vals) total += v;\nSystem.out.println(total);",
                                        "exercise_output": "12",
                                        "real_world_application": "Buffers, lookup tables, and matrix computations.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "strings",
                        "title": "Strings",
                        "difficulty": "beginner",
                        "prerequisites": ["variables"],
                        "subtopics": [
                            {
                                "id": "string_methods",
                                "title": "Immutable Strings",
                                "concepts": [
                                    {
                                        "slug": "string_ops",
                                        "title": "String Methods & .equals()",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.variables.declaration", "java.operators.arithmetic_logic"],
                                        "explanation": "Java Strings are immutable objects. Always compare String contents with .equals(), not ==.",
                                        "code": 'String lang = "Java";\nSystem.out.println(lang.toUpperCase());\nSystem.out.println(lang.equals("Java"));',
                                        "expected_output": "JAVA\ntrue",
                                        "line_by_line": [
                                            'String lang = "Java"; — Creates a String object.',
                                            "lang.toUpperCase() — Returns a new uppercase String.",
                                            'lang.equals("Java") — Safely compares character contents.',
                                        ],
                                        "exercise_prompt": 'Given String s = "code", print its length and uppercase version.',
                                        "starter_code": 'String s = "code";\n// Print length and uppercase',
                                        "solution": 'String s = "code";\nSystem.out.println(s.length() + " " + s.toUpperCase());',
                                        "exercise_output": "4 CODE",
                                        "real_world_application": "Parsing user input, URLs, and log messages.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "methods",
                        "title": "Methods",
                        "difficulty": "beginner",
                        "prerequisites": ["variables", "loops"],
                        "subtopics": [
                            {
                                "id": "parameters_return",
                                "title": "Parameters & Return Values",
                                "concepts": [
                                    {
                                        "slug": "method_definition",
                                        "title": "Defining and Calling Methods",
                                        "difficulty": "beginner",
                                        "prerequisite_ids": ["java.variables.declaration", "java.conditions.if_else"],
                                        "explanation": "Methods encapsulate reusable logic with a return type, name, and parameter list.",
                                        "code": "static int add(int a, int b) {\n    return a + b;\n}\nSystem.out.println(add(3, 4));",
                                        "expected_output": "7",
                                        "line_by_line": [
                                            "static int add(int a, int b) — Declares a method returning an int.",
                                            "return a + b; — Returns the sum to the caller.",
                                            "System.out.println(add(3, 4)); — Calls add and prints 7.",
                                        ],
                                        "exercise_prompt": "Write a static method square(int x) that returns x * x and print square(5).",
                                        "starter_code": "// Define square(int x) and call it with 5",
                                        "solution": "static int square(int x) {\n    return x * x;\n}\nSystem.out.println(square(5));",
                                        "exercise_output": "25",
                                        "real_world_application": "Modularizing business logic into testable units.",
                                    }
                                ],
                            }
                        ],
                    },
                ],
            },
            {
                "id": "oop",
                "title": "Object-Oriented Programming",
                "topics": [
                    {
                        "id": "classes_objects",
                        "title": "Classes and Objects",
                        "difficulty": "intermediate",
                        "prerequisites": ["methods"],
                        "subtopics": [
                            {
                                "id": "class_and_instance",
                                "title": "Class Declaration & Object Creation",
                                "concepts": [
                                    {
                                        "slug": "class_declaration",
                                        "title": "Class Declaration",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.methods.method_definition"],
                                        "explanation": "A class is a blueprint defining fields (state) and methods (behavior) for objects.",
                                        "code": 'class Car {\n    String brand;\n    void honk() {\n        System.out.println(brand + " says Beep!");\n    }\n}',
                                        "expected_output": "(Blueprint compiled; instantiate to run)",
                                        "line_by_line": [
                                            "class Car { — Defines the Car blueprint.",
                                            "String brand; — Instance variable storing each car's brand.",
                                            "void honk() — Instance method using the brand field.",
                                        ],
                                        "exercise_prompt": "Declare a Book class with a String title field and a void printTitle() method.",
                                        "starter_code": "class Book {\n    // Add field and method\n}",
                                        "solution": "class Book {\n    String title;\n    void printTitle() {\n        System.out.println(title);\n    }\n}",
                                        "exercise_output": "(Class compiles)",
                                        "real_world_application": "Modeling domain entities like User, Order, and Invoice.",
                                    },
                                    {
                                        "slug": "object_creation",
                                        "title": "Object Creation & Instance Variables",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.classes_objects.class_declaration"],
                                        "explanation": "Objects are concrete instances of a class created with the new keyword.",
                                        "code": 'Car c = new Car();\nc.brand = "Toyota";\nc.honk();',
                                        "expected_output": "Toyota says Beep!",
                                        "line_by_line": [
                                            "Car c = new Car(); — Allocates a Car object on the heap.",
                                            'c.brand = "Toyota"; — Assigns the instance variable.',
                                            "c.honk(); — Invokes the method on c.",
                                        ],
                                        "exercise_prompt": "Instantiate a Book object, set title to 'Clean Code', and call printTitle().",
                                        "starter_code": "Book b = new Book();\n// Set title and print",
                                        "solution": 'Book b = new Book();\nb.title = "Clean Code";\nb.printTitle();',
                                        "exercise_output": "Clean Code",
                                        "real_world_application": "Creating DTOs and service objects at runtime.",
                                    },
                                ],
                            }
                        ],
                    },
                    {
                        "id": "constructors",
                        "title": "Constructors",
                        "difficulty": "intermediate",
                        "prerequisites": ["classes_objects"],
                        "subtopics": [
                            {
                                "id": "constructor_init",
                                "title": "Parameterized Constructors",
                                "concepts": [
                                    {
                                        "slug": "parameterized_constructor",
                                        "title": "Constructors & this Keyword",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.classes_objects.object_creation"],
                                        "explanation": "A constructor runs automatically when an object is created with new, initializing its required fields.",
                                        "code": 'class User {\n    String name;\n    User(String name) {\n        this.name = name;\n    }\n}\nUser u = new User("Asha");\nSystem.out.println(u.name);',
                                        "expected_output": "Asha",
                                        "line_by_line": [
                                            "User(String name) — Constructor matching the class name.",
                                            "this.name = name; — Distinguishes instance field from parameter.",
                                            'User u = new User("Asha"); — Passes initial state at creation.',
                                        ],
                                        "exercise_prompt": "Add a constructor Point(int x, int y) and print x + y for new Point(3, 4).",
                                        "starter_code": "class Point {\n    int x, y;\n    // Add constructor\n}",
                                        "solution": "class Point {\n    int x, y;\n    Point(int x, int y) { this.x = x; this.y = y; }\n}\nPoint p = new Point(3, 4);\nSystem.out.println(p.x + p.y);",
                                        "exercise_output": "7",
                                        "real_world_application": "Dependency injection and guaranteeing valid object initialization.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "encapsulation",
                        "title": "Encapsulation",
                        "difficulty": "intermediate",
                        "prerequisites": ["constructors"],
                        "subtopics": [
                            {
                                "id": "getters_setters",
                                "title": "Access Modifiers, Private Fields, Getters & Setters",
                                "concepts": [
                                    {
                                        "slug": "access_modifiers",
                                        "title": "Private Fields with Getters & Setters",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.constructors.parameterized_constructor"],
                                        "explanation": "Encapsulation hides internal state using private fields and exposes controlled access through public getter and setter methods.",
                                        "code": "class BankAccount {\n    private double balance = 0;\n    public void deposit(double amt) {\n        if (amt > 0) balance += amt;\n    }\n    public double getBalance() { return balance; }\n}\nBankAccount acc = new BankAccount();\nacc.deposit(150);\nSystem.out.println(acc.getBalance());",
                                        "expected_output": "150.0",
                                        "line_by_line": [
                                            "private double balance = 0; — Prevents direct external mutation.",
                                            "if (amt > 0) balance += amt; — Validates invariant before updating.",
                                            "public double getBalance() — Safe read-only accessor.",
                                        ],
                                        "exercise_prompt": "Create a Person class with private int age and setAge(int a) that ignores negative values.",
                                        "starter_code": "class Person {\n    private int age;\n    // Add setAge and getAge\n}",
                                        "solution": "class Person {\n    private int age;\n    public void setAge(int a) { if (a >= 0) this.age = a; }\n    public int getAge() { return age; }\n}",
                                        "exercise_output": "(Validates non-negative age)",
                                        "real_world_application": "Protecting invariants in banking, auth, and domain models.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "inheritance",
                        "title": "Inheritance",
                        "difficulty": "intermediate",
                        "prerequisites": ["classes_objects", "encapsulation"],
                        "subtopics": [
                            {
                                "id": "extends_super",
                                "title": "Parent/Child Classes, extends & super",
                                "concepts": [
                                    {
                                        "slug": "extends_super",
                                        "title": "extends, super & Method Overriding",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.classes_objects.object_creation", "java.encapsulation.access_modifiers"],
                                        "explanation": "Inheritance lets a child class reuse and specialize a parent class using extends, call parent constructors/methods with super, and override behavior.",
                                        "code": 'class Animal {\n    void speak() { System.out.println("Sound"); }\n}\nclass Dog extends Animal {\n    @Override\n    void speak() { System.out.println("Bark"); }\n}\nAnimal a = new Dog();\na.speak();',
                                        "expected_output": "Bark",
                                        "line_by_line": [
                                            "class Dog extends Animal — Dog inherits from Animal.",
                                            "@Override void speak() — Replaces Animal's speak implementation.",
                                            "Animal a = new Dog(); a.speak(); — Calls Dog's overridden speak().",
                                        ],
                                        "exercise_prompt": "Create Vehicle with start() printing 'Starting' and ElectricCar extending Vehicle overriding start() to print 'Silent start'.",
                                        "starter_code": "class Vehicle { void start() { System.out.println(\"Starting\"); } }\n// Extend Vehicle",
                                        "solution": 'class Vehicle { void start() { System.out.println("Starting"); } }\nclass ElectricCar extends Vehicle {\n    @Override void start() { System.out.println("Silent start"); }\n}\nnew ElectricCar().start();',
                                        "exercise_output": "Silent start",
                                        "real_world_application": "Framework base classes and shared service hierarchies.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "polymorphism",
                        "title": "Polymorphism",
                        "difficulty": "intermediate",
                        "prerequisites": ["inheritance"],
                        "subtopics": [
                            {
                                "id": "overloading_overriding",
                                "title": "Compile-time & Runtime Polymorphism",
                                "concepts": [
                                    {
                                        "slug": "runtime_polymorphism",
                                        "title": "Method Overloading & Runtime Polymorphism",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.inheritance.extends_super"],
                                        "explanation": "Overloading defines multiple methods with the same name but different parameters. Runtime polymorphism dispatches overridden methods based on the actual object type.",
                                        "code": "class Calc {\n    int add(int a, int b) { return a + b; }\n    double add(double a, double b) { return a + b; }\n}\nCalc c = new Calc();\nSystem.out.println(c.add(2, 3));\nSystem.out.println(c.add(2.5, 1.5));",
                                        "expected_output": "5\n4.0",
                                        "line_by_line": [
                                            "int add(int a, int b) — Integer overload.",
                                            "double add(double a, double b) — Double overload.",
                                            "c.add(...) — Compiler picks the matching overload.",
                                        ],
                                        "exercise_prompt": "Overload a greet() method: greet() prints 'Hello' and greet(String name) prints 'Hello, ' + name.",
                                        "starter_code": "class Greeter {\n    // Add overloaded greet methods\n}",
                                        "solution": 'class Greeter {\n    void greet() { System.out.println("Hello"); }\n    void greet(String name) { System.out.println("Hello, " + name); }\n}',
                                        "exercise_output": "Hello\nHello, Sam",
                                        "real_world_application": "Payment processors, notification senders, and strategy patterns.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "interfaces",
                        "title": "Interfaces",
                        "difficulty": "intermediate",
                        "prerequisites": ["polymorphism"],
                        "subtopics": [
                            {
                                "id": "interface_contracts",
                                "title": "Contracts & Multiple Implementation",
                                "concepts": [
                                    {
                                        "slug": "interface_basics",
                                        "title": "Defining & Implementing Interfaces",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.polymorphism.runtime_polymorphism"],
                                        "explanation": "An interface defines a capability contract without tying classes to a single inheritance tree. A class can implement multiple interfaces.",
                                        "code": 'interface Payable {\n    double pay();\n}\nclass Freelancer implements Payable {\n    public double pay() { return 500.0; }\n}\nPayable p = new Freelancer();\nSystem.out.println(p.pay());',
                                        "expected_output": "500.0",
                                        "line_by_line": [
                                            "interface Payable — Declares abstract pay() contract.",
                                            "implements Payable — Promises to implement pay().",
                                            "Payable p = new Freelancer(); — Programs to the interface.",
                                        ],
                                        "exercise_prompt": "Create interface Drawable with void draw() and implement it in Circle printing 'Drawing circle'.",
                                        "starter_code": "interface Drawable { void draw(); }\n// Implement Circle",
                                        "solution": 'interface Drawable { void draw(); }\nclass Circle implements Drawable {\n    public void draw() { System.out.println("Drawing circle"); }\n}\nnew Circle().draw();',
                                        "exercise_output": "Drawing circle",
                                        "real_world_application": "Spring dependency injection, repositories, and plugin APIs.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "abstraction",
                        "title": "Abstraction",
                        "difficulty": "intermediate",
                        "prerequisites": ["inheritance", "interfaces"],
                        "subtopics": [
                            {
                                "id": "abstract_classes",
                                "title": "Abstract Classes & Template Methods",
                                "concepts": [
                                    {
                                        "slug": "abstract_class",
                                        "title": "Abstract Classes vs Interfaces",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.inheritance.extends_super", "java.interfaces.interface_basics"],
                                        "explanation": "Abstract classes combine shared concrete state/methods with abstract methods that subclasses must implement.",
                                        "code": 'abstract class Shape {\n    abstract double area();\n}\nclass Square extends Shape {\n    double side = 4;\n    double area() { return side * side; }\n}\nSystem.out.println(new Square().area());',
                                        "expected_output": "16.0",
                                        "line_by_line": [
                                            "abstract class Shape — Cannot be instantiated directly.",
                                            "abstract double area(); — Subclasses must provide implementation.",
                                            "new Square().area() — Executes concrete subclass method.",
                                        ],
                                        "exercise_prompt": "Create abstract class Logger with abstract void log(String msg) and a ConsoleLogger subclass.",
                                        "starter_code": "abstract class Logger { abstract void log(String msg); }\n// Subclass ConsoleLogger",
                                        "solution": "abstract class Logger { abstract void log(String msg); }\nclass ConsoleLogger extends Logger {\n    void log(String msg) { System.out.println(msg); }\n}",
                                        "exercise_output": "(Logs message to console)",
                                        "real_world_application": "Template Method pattern in HTTP clients and data pipelines.",
                                    }
                                ],
                            }
                        ],
                    },
                ],
            },
            {
                "id": "advanced",
                "title": "Robustness, Collections & Enterprise Java",
                "topics": [
                    {
                        "id": "exception_handling",
                        "title": "Exception Handling",
                        "difficulty": "intermediate",
                        "prerequisites": ["inheritance"],
                        "subtopics": [
                            {
                                "id": "try_catch_finally",
                                "title": "try-catch-finally & Custom Exceptions",
                                "concepts": [
                                    {
                                        "slug": "try_catch",
                                        "title": "Handling Runtime & Checked Exceptions",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.inheritance.extends_super"],
                                        "explanation": "try-catch blocks intercept exceptions gracefully so the application can recover or log meaningful errors.",
                                        "code": 'try {\n    int x = 10 / 0;\n} catch (ArithmeticException e) {\n    System.out.println("Cannot divide by zero");\n}',
                                        "expected_output": "Cannot divide by zero",
                                        "line_by_line": [
                                            "try { int x = 10 / 0; } — Throws ArithmeticException.",
                                            "catch (ArithmeticException e) — Catches the specific exception.",
                                            'System.out.println("Cannot divide by zero"); — Handles error cleanly.',
                                        ],
                                        "exercise_prompt": "Wrap Integer.parseInt(\"abc\") in try-catch for NumberFormatException and print 'Invalid number'.",
                                        "starter_code": "try {\n    Integer.parseInt(\"abc\");\n} catch (Exception e) {\n    // Handle\n}",
                                        "solution": 'try {\n    Integer.parseInt("abc");\n} catch (NumberFormatException e) {\n    System.out.println("Invalid number");\n}',
                                        "exercise_output": "Invalid number",
                                        "real_world_application": "REST API error handlers and resilient I/O.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "collections",
                        "title": "Collections",
                        "difficulty": "intermediate",
                        "prerequisites": ["arrays", "interfaces"],
                        "subtopics": [
                            {
                                "id": "list_set_map",
                                "title": "ArrayList, HashSet & HashMap",
                                "concepts": [
                                    {
                                        "slug": "arraylist_hashmap",
                                        "title": "Dynamic Lists and Key-Value Maps",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.arrays.array_basics", "java.interfaces.interface_basics"],
                                        "explanation": "The Collections Framework provides dynamic List, unique Set, and key-value Map implementations.",
                                        "code": 'import java.util.*;\nMap<String, Integer> scores = new HashMap<>();\nscores.put("Ana", 95);\nSystem.out.println(scores.get("Ana"));',
                                        "expected_output": "95",
                                        "line_by_line": [
                                            "Map<String, Integer> scores = new HashMap<>(); — Creates a key-value map.",
                                            'scores.put("Ana", 95); — Stores entry.',
                                            'scores.get("Ana") — Retrieves value in O(1) average time.',
                                        ],
                                        "exercise_prompt": "Create an ArrayList<String>, add 'Java' and 'Dart', and print its size.",
                                        "starter_code": "List<String> langs = new ArrayList<>();\n// Add items and print size",
                                        "solution": 'List<String> langs = new ArrayList<>();\nlangs.add("Java");\nlangs.add("Dart");\nSystem.out.println(langs.size());',
                                        "exercise_output": "2",
                                        "real_world_application": "Caching, indexing, and in-memory data aggregation.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "generics",
                        "title": "Generics",
                        "difficulty": "advanced",
                        "prerequisites": ["collections"],
                        "subtopics": [
                            {
                                "id": "generic_classes",
                                "title": "Type Parameters & Bounded Generics",
                                "concepts": [
                                    {
                                        "slug": "generic_box",
                                        "title": "Generic Classes & Methods",
                                        "difficulty": "advanced",
                                        "prerequisite_ids": ["java.collections.arraylist_hashmap"],
                                        "explanation": "Generics parameterize types at compile time so classes and methods remain type-safe without casting.",
                                        "code": 'class Box<T> {\n    private T value;\n    Box(T value) { this.value = value; }\n    T get() { return value; }\n}\nBox<String> b = new Box<>("OK");\nSystem.out.println(b.get());',
                                        "expected_output": "OK",
                                        "line_by_line": [
                                            "class Box<T> — Declares type parameter T.",
                                            'Box<String> b = new Box<>("OK"); — Binds T to String.',
                                            "b.get() — Returns String with compile-time type safety.",
                                        ],
                                        "exercise_prompt": "Instantiate Box<Integer> with 42 and print b.get().",
                                        "starter_code": "Box<Integer> b = // ...",
                                        "solution": "Box<Integer> b = new Box<>(42);\nSystem.out.println(b.get());",
                                        "exercise_output": "42",
                                        "real_world_application": "ApiResponse<T> wrappers and generic DAO repositories.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "multithreading",
                        "title": "Multithreading",
                        "difficulty": "advanced",
                        "prerequisites": ["interfaces", "exception_handling"],
                        "subtopics": [
                            {
                                "id": "threads_runnable",
                                "title": "Runnable & ExecutorService",
                                "concepts": [
                                    {
                                        "slug": "runnable_thread",
                                        "title": "Concurrent Tasks with Runnable",
                                        "difficulty": "advanced",
                                        "prerequisite_ids": ["java.interfaces.interface_basics", "java.exception_handling.try_catch"],
                                        "explanation": "Threads enable concurrent execution. Implement Runnable or use ExecutorService thread pools for scalable concurrency.",
                                        "code": 'Runnable task = () -> System.out.println("Running in worker");\nThread t = new Thread(task);\nt.start();\nt.join();',
                                        "expected_output": "Running in worker",
                                        "line_by_line": [
                                            "Runnable task = () -> ... — Defines work to run concurrently.",
                                            "new Thread(task).start(); — Launches a new OS thread.",
                                            "t.join(); — Waits for completion.",
                                        ],
                                        "exercise_prompt": "Create a Thread with a Runnable printing 'Task done' and start it.",
                                        "starter_code": "// Start a thread",
                                        "solution": 'new Thread(() -> System.out.println("Task done")).start();',
                                        "exercise_output": "Task done",
                                        "real_world_application": "Background job queues and parallel web scraping.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "file_handling",
                        "title": "File Handling",
                        "difficulty": "intermediate",
                        "prerequisites": ["exception_handling"],
                        "subtopics": [
                            {
                                "id": "nio_files",
                                "title": "java.nio.file.Files",
                                "concepts": [
                                    {
                                        "slug": "read_write_files",
                                        "title": "Reading & Writing Files with NIO",
                                        "difficulty": "intermediate",
                                        "prerequisite_ids": ["java.exception_handling.try_catch"],
                                        "explanation": "java.nio.file.Files provides clean one-line methods to read and write UTF-8 text files safely.",
                                        "code": 'import java.nio.file.*;\nPath p = Path.of("note.txt");\nFiles.writeString(p, "Hello File");\nSystem.out.println(Files.readString(p));',
                                        "expected_output": "Hello File",
                                        "line_by_line": [
                                            'Path.of("note.txt") — Creates a platform-independent path.',
                                            "Files.writeString(...) — Writes text to disk.",
                                            "Files.readString(p) — Reads full file content.",
                                        ],
                                        "exercise_prompt": "Use Files.writeString to write 'Log' to Path.of('app.log').",
                                        "starter_code": 'Path p = Path.of("app.log");\n// Write string',
                                        "solution": 'Files.writeString(Path.of("app.log"), "Log");',
                                        "exercise_output": "(Writes app.log)",
                                        "real_world_application": "Config loaders, CSV exporters, and log writers.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "jdbc",
                        "title": "JDBC",
                        "difficulty": "advanced",
                        "prerequisites": ["exception_handling", "interfaces"],
                        "subtopics": [
                            {
                                "id": "prepared_statements",
                                "title": "Connections & PreparedStatement",
                                "concepts": [
                                    {
                                        "slug": "jdbc_query",
                                        "title": "Parameterized Queries with PreparedStatement",
                                        "difficulty": "advanced",
                                        "prerequisite_ids": ["java.exception_handling.try_catch", "java.interfaces.interface_basics"],
                                        "explanation": "JDBC connects Java to relational databases. Always use PreparedStatement with ? placeholders to prevent SQL injection.",
                                        "code": 'String sql = "SELECT name FROM users WHERE id = ?";\ntry (PreparedStatement ps = conn.prepareStatement(sql)) {\n    ps.setInt(1, 42);\n    ResultSet rs = ps.executeQuery();\n}',
                                        "expected_output": "(Executes parameterized query safely)",
                                        "line_by_line": [
                                            "String sql = ... WHERE id = ? — Uses a bind parameter.",
                                            "try (PreparedStatement ps = ...) — Auto-closes resource.",
                                            "ps.setInt(1, 42); — Safely binds integer parameter.",
                                        ],
                                        "exercise_prompt": "Write a PreparedStatement SQL string to insert (email, name) into users.",
                                        "starter_code": 'String sql = "";',
                                        "solution": 'String sql = "INSERT INTO users (email, name) VALUES (?, ?)";',
                                        "exercise_output": "(Valid parameterized SQL)",
                                        "real_world_application": "Relational database persistence and ORM foundations.",
                                    }
                                ],
                            }
                        ],
                    },
                    {
                        "id": "advanced_java",
                        "title": "Advanced Java",
                        "difficulty": "professional",
                        "prerequisites": ["generics", "collections", "multithreading"],
                        "subtopics": [
                            {
                                "id": "streams_lambdas",
                                "title": "Streams API & Lambdas",
                                "concepts": [
                                    {
                                        "slug": "streams_pipeline",
                                        "title": "Functional Streams & Pipelines",
                                        "difficulty": "professional",
                                        "prerequisite_ids": ["java.generics.generic_box", "java.collections.arraylist_hashmap"],
                                        "explanation": "Java Streams process collections declaratively using filter, map, and collect pipelines.",
                                        "code": "import java.util.*;\nList<Integer> nums = List.of(1, 2, 3, 4);\nint evenSum = nums.stream().filter(n -> n % 2 == 0).mapToInt(n -> n).sum();\nSystem.out.println(evenSum);",
                                        "expected_output": "6",
                                        "line_by_line": [
                                            "nums.stream() — Opens a stream pipeline.",
                                            ".filter(n -> n % 2 == 0) — Keeps even numbers (2, 4).",
                                            ".mapToInt(n -> n).sum() — Sums them to 6.",
                                        ],
                                        "exercise_prompt": "Use a stream to count strings in List.of(\"a\", \"bb\", \"ccc\") with length > 1.",
                                        "starter_code": 'long count = List.of("a", "bb", "ccc").stream()...;',
                                        "solution": 'long count = List.of("a", "bb", "ccc").stream().filter(s -> s.length() > 1).count();',
                                        "exercise_output": "2",
                                        "real_world_application": "Data transformation pipelines in Spring Boot microservices.",
                                    }
                                ],
                            }
                        ],
                    },
                ],
            },
        ],
    )
