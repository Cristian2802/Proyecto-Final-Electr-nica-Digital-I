module clock_enable(

    input wire clk,
    input wire rst,

    output reg tick_1s

);

    // ==========================================
    // CONTADOR
    // ==========================================

    reg [25:0] counter;

    // ==========================================
    // 50 millones ciclos = 1 segundo
    // ==========================================

    parameter MAX_COUNT = 50_000_000;

    // ==========================================
    // GENERADOR DE TICK
    // ==========================================

    always @(posedge clk or posedge rst)
    begin

        // RESET
        if(rst)
        begin

            counter <= 0;
            tick_1s <= 0;

        end

        else
        begin

            // Contador normal
            if(counter < MAX_COUNT - 1)
            begin

                counter <= counter + 1;

                tick_1s <= 0;

            end

            // Llegó a 1 segundo
            else
            begin

                counter <= 0;

                tick_1s <= 1;

            end

        end

    end

endmodule