module simulated_clock(

    input wire clk,
    input wire rst,
    input wire tick_1s,

    output reg [4:0] seconds,
    output reg [4:0] hours

);

    always @(posedge clk or posedge rst)
    begin

        // RESET
        if(rst)
        begin

            seconds <= 0;
            hours <= 0;

        end

        else
        begin

            // Solo avanzar con tick
            if(tick_1s)
            begin

                // 30 segundos = 1 hora
                if(seconds < 29)
                begin

                    seconds <= seconds + 1;

                end

                else
                begin

                    seconds <= 0;

                    // Avanzar hora
                    if(hours < 23)
                        hours <= hours + 1;
                    else
                        hours <= 0;

                end

            end

        end

    end

endmodule