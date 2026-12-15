module TileMultiplier
    #(parameter N = 512, SIZE_TMVP = 32 ,DATA_WIDTH = 4)
        (clk, reset, 
        start, 
        address_1, address_1_isRow,
        address_2, address_2_isRow,
        address_valid,
        address_vec_1, address_vec_2, address_vec_valid,
		data_row_data_1, data_row_data_2, data_row_valid,
		data_vec_data_1, data_vec_data_2, data_vec_valid,
        m_axis_tdata, m_axis_tvalid);

    //____________________IO____________________
    // clk and reset
    input   wire                        		clk;
    input   wire                        		reset;
    // saxis
    input   wire                       	 		start;
    input	wire	signed	[DATA_WIDTH-1:0]   	data_row_data_1;
    input	wire	signed  [DATA_WIDTH-1:0]   	data_row_data_2;
	input	wire                               	data_row_valid;  
    input	wire    signed  [DATA_WIDTH-1:0]   	data_vec_data_1;
    input	wire	signed  [DATA_WIDTH-1:0]   	data_vec_data_2;
    input	wire                               	data_vec_valid;  
    output  reg     [$clog2(N)-1:0]     		address_1;
    output  reg     [$clog2(N)-1:0]     		address_2;
    output  reg                         		address_1_isRow;
    output  reg                         		address_2_isRow;
    output  reg                         		address_valid;
    output  reg     [$clog2(N)-1:0]     		address_vec_1;
    output  reg     [$clog2(N)-1:0]     		address_vec_2;
    output  reg          						address_vec_valid;
    // maxis
    output  reg     [DATA_WIDTH-1:0] 			m_axis_tdata;
    output  reg                         		m_axis_tvalid;
    //____________________IO____________________


    //____________________Regs_and_Wires____________________
	// FSM
    localparam IDLE = 2'b00;
    localparam TMVP_BUSY = 2'b01;
    localparam TMVP_FREE = 2'b11;
    // localparam RESULT = 2'b10;
	reg             [1:0]               		state;
	reg 	signed	[$clog2(N/SIZE_TMVP):0]		row_idx;
	reg 	signed	[$clog2(N/SIZE_TMVP):0]		col_idx, col_idx_D, col_idx_D2, col_idx_D3;
	reg 	signed	[$clog2(N/SIZE_TMVP)+1:0]	row_col_difference; // row - col
	reg 	signed	[$clog2(N/SIZE_TMVP)+1:0]	col_row_difference; // col - row
    // TMVP 2
    reg                                 		start_TMVP;
	wire										ready; 
	reg											ready_D, ready_D2; 
    wire            [$clog2(SIZE_TMVP)-1:0]		address_1_TMVP;
    wire                						address_1_isRow_TMVP;
    wire            [$clog2(SIZE_TMVP)-1:0]     address_2_TMVP;
    wire                                		address_2_isRow_TMVP;
    wire                                		address_row_valid_TMVP;  
    wire            [$clog2(SIZE_TMVP)-1:0]     address_vec_1_TMVP;
    wire            [$clog2(SIZE_TMVP)-1:0]     address_vec_2_TMVP;
    wire                                		address_vec_valid_TMVP;
	wire	signed	[DATA_WIDTH-1:0]			m_axis_tdata_TMVP;  
	reg 	signed	[DATA_WIDTH-1:0]			m_axis_tdata_TMVP_D, m_axis_tdata_TMVP_D2, m_axis_tdata_TMVP_D3;  
	wire										m_axis_tvalid_TMVP;
	reg											m_axis_tvalid_TMVP_D, m_axis_tvalid_TMVP_D2, m_axis_tvalid_TMVP_D3;
	// Result RAM 
	reg			[$clog2(N)-1:0]					ram_result_write_address;
	reg			[$clog2(N)-1:0]					ram_result_read_address;
	reg			[DATA_WIDTH-1:0] 				ram_result_write_data;
	wire		[DATA_WIDTH-1:0] 				ram_result_read_data;
	reg			[DATA_WIDTH-1:0] 				previous_data;
	reg 		 								ram_result_write_en;
	reg 		[$clog2(SIZE_TMVP)-1:0] 		counter_result, counter_result_D, counter_result_D2, counter_result_D3;
	reg			[$clog2(N)-1:0]					ram_result_base_address, ram_result_base_address_D, ram_result_base_address_D2, ram_result_base_address_D3;
	// Result
	reg			[$clog2(N):0]					result_ram_address_counter;
	reg  										temp_valid_for_result, temp_valid_for_result_D, temp_valid_for_result_D2;
    //____________________Regs_and_Wires____________________

    //____________________TMVP____________________
	TMVP2 #(.N(SIZE_TMVP), .DATA_WIDTH(DATA_WIDTH)) TMVP2_Inst
        (.clk(clk), .reset(reset), 
        .start(start_TMVP), .ready(ready),
		.data_row_data_1(data_row_data_1), .data_row_data_2(data_row_data_2), .data_row_valid(data_row_valid),
		.data_vec_data_1(data_vec_data_1), .data_vec_data_2(data_vec_data_2), .data_vec_valid(data_vec_valid),
		.address_1(address_1_TMVP), .address_1_isRow(address_1_isRow_TMVP),
		.address_2(address_2_TMVP), .address_2_isRow(address_2_isRow_TMVP),
		.address_row_valid(address_row_valid_TMVP),
		.address_vec_1(address_vec_1_TMVP), .address_vec_2(address_vec_2_TMVP), .address_vec_valid(address_vec_valid_TMVP),
        .m_axis_tdata(m_axis_tdata_TMVP), .m_axis_tvalid(m_axis_tvalid_TMVP));
	always @(posedge clk) begin
		ready_D						<=	ready;
		ready_D2					<=	ready;
	end			
    //____________________TMVP____________________

    //____________________FSM____________________
	always @(posedge clk) begin
		if (!reset) begin
			state		<=	IDLE;
		end
		else begin
			case (state)
				IDLE: begin
					if (start) begin
						state		<=	TMVP_FREE;
					end
				end	 
				TMVP_FREE: begin
					state			<=	TMVP_BUSY;
				end
				TMVP_BUSY: begin
					if (ready	&&	!ready_D) begin
						if (row_idx == (N/SIZE_TMVP-1)	&&	col_idx == (N/SIZE_TMVP-1)) begin
							state	<=	IDLE;
						end
						else begin
							state	<=	TMVP_FREE;
						end
					end
				end
				default: begin
					state			<=	IDLE;
				end	 
			endcase
		end
	end
	always @(posedge clk) begin
		case (state)
			IDLE: begin
				row_idx				<=	0;
				col_idx				<=	0;
			end 
			TMVP_BUSY: begin
				if (ready	&&	!ready_D) begin
					if (col_idx == (N/SIZE_TMVP-1)) begin
						col_idx		<=	0;
						row_idx		<=	row_idx	+ 1;
					end
					else begin
						col_idx		<=	col_idx	+ 1;
						row_idx		<=	row_idx;
					end
				end
			end
			default: begin
				row_idx				<=	row_idx;
				col_idx				<=	col_idx;
			end
		endcase
	end
	always @(posedge clk) begin
		if (state	==	TMVP_FREE) begin
			row_col_difference		<=	$signed(row_idx)	-	$signed(col_idx);
			col_row_difference		<=	$signed(col_idx)	-	$signed(row_idx);
		end
	end
    //____________________FSM____________________
    
	//____________________TMVP_Control____________________
	always @(posedge clk) begin
		if (state	==	TMVP_FREE) begin
			start_TMVP				<=	1'b1;
		end
		else begin
			start_TMVP				<=	1'b0;
		end
	end
	//____________________TMVP_Control____________________

    //____________________Address_Modification____________________
	// MATRIX
	generate
		if (SIZE_TMVP == 32) begin
			always @(posedge clk) begin
				if (row_col_difference[$clog2(N/SIZE_TMVP)]) begin	// negative
					if (address_1_isRow_TMVP) begin
						address_1				<=	(col_row_difference << 5)	+ address_1_TMVP;
					end
					else begin
						address_1				<=	(col_row_difference << 5)	- address_1_TMVP;
					end
					if (address_2_isRow_TMVP) begin
						address_2				<=	(col_row_difference << 5)	+ address_2_TMVP;
					end
					else begin
						address_2				<=	(col_row_difference << 5)	- address_2_TMVP;
					end
					address_1_isRow				<=	1'b1;
					address_2_isRow				<=	1'b1;
				end
				else begin
					if (|row_col_difference) begin // not equals zero
						if (address_1_isRow_TMVP) begin
							address_1			<=	(row_col_difference << 5) - address_1_TMVP;
						end
						else begin
							address_1			<=	(row_col_difference << 5) + address_1_TMVP;
						end
						if (address_2_isRow_TMVP) begin
							address_2			<=	(row_col_difference << 5) - address_2_TMVP;
						end
						else begin
							address_2			<=	(row_col_difference << 5) + address_2_TMVP;
						end
						address_1_isRow			<=	1'b0;
						address_2_isRow			<=	1'b0;
					end
					else begin
						address_1				<=	address_1_TMVP;
						address_2				<=	address_2_TMVP;
						address_1_isRow			<=	address_1_isRow_TMVP;
						address_2_isRow			<=	address_2_isRow_TMVP;
					end
				end
				address_valid					<=	address_row_valid_TMVP;		
			end
			// VEC
			always @(posedge clk) begin
				address_vec_1					<=	(col_idx << 5) + address_vec_1_TMVP;
				address_vec_2					<=	(col_idx << 5) + address_vec_2_TMVP;
				address_vec_valid				<=	address_vec_valid_TMVP;
			end
		end
		else if (SIZE_TMVP == 20) begin
			always @(posedge clk) begin
				if (row_col_difference[$clog2(N/SIZE_TMVP)]) begin	// negative
					if (address_1_isRow_TMVP) begin
						address_1				<=	(col_row_difference << 4) + (col_row_difference << 2)	+ address_1_TMVP;
					end
					else begin
						address_1				<=  (col_row_difference << 4) + (col_row_difference << 2)	- address_1_TMVP;
					end
					if (address_2_isRow_TMVP) begin
						address_2				<=	(col_row_difference << 4) + (col_row_difference << 2)	+ address_2_TMVP;
					end
					else begin
						address_2				<=	(col_row_difference << 4) + (col_row_difference << 2)	- address_2_TMVP;
					end
					address_1_isRow				<=	1'b1;
					address_2_isRow				<=	1'b1;
				end
				else begin
					if (|row_col_difference) begin // not equals zero
						if (address_1_isRow_TMVP) begin
							address_1			<=	(row_col_difference << 4) + (row_col_difference << 2)	- address_1_TMVP;
						end
						else begin
							address_1			<=	(row_col_difference << 4) + (row_col_difference << 2)	+ address_1_TMVP;
						end
						if (address_2_isRow_TMVP) begin
							address_2			<=	(row_col_difference << 4) + (row_col_difference << 2)	- address_2_TMVP;
						end
						else begin
							address_2			<=	(row_col_difference << 4) + (row_col_difference << 2)	+ address_2_TMVP;
						end
						address_1_isRow			<=	1'b0;
						address_2_isRow			<=	1'b0;
					end
					else begin
						address_1				<=	address_1_TMVP;
						address_2				<=	address_2_TMVP;
						address_1_isRow			<=	address_1_isRow_TMVP;
						address_2_isRow			<=	address_2_isRow_TMVP;
					end
				end
				address_valid					<=	address_row_valid_TMVP;		
			end
			// VEC
			always @(posedge clk) begin
				address_vec_1					<=	(col_idx << 4) + (col_idx << 2) + address_vec_1_TMVP;
				address_vec_2					<=	(col_idx << 4) + (col_idx << 2) + address_vec_2_TMVP;
				address_vec_valid				<=	address_vec_valid_TMVP;
			end
		end
		else begin // SIZE_TMVP == 24
			always @(posedge clk) begin
				if (row_col_difference[$clog2(N/SIZE_TMVP)]) begin	// negative
					if (address_1_isRow_TMVP) begin
						address_1				<=	(col_row_difference << 4) + (col_row_difference << 3)	+ address_1_TMVP;
					end
					else begin
						address_1				<=	(col_row_difference << 4) + (col_row_difference << 3)	- address_1_TMVP;
					end
					if (address_2_isRow_TMVP) begin
						address_2				<=	(col_row_difference << 4) + (col_row_difference << 3)	+ address_2_TMVP;
					end
					else begin
						address_2				<=	(col_row_difference << 4) +  (col_row_difference << 3)	- address_2_TMVP;
					end
					address_1_isRow				<=	1'b1;
					address_2_isRow				<=	1'b1;
				end
				else begin
					if (|row_col_difference) begin // not equals zero
						if (address_1_isRow_TMVP) begin
							address_1			<=	(row_col_difference << 4) + (row_col_difference << 3)	- address_1_TMVP;
						end
						else begin
							address_1			<=	(row_col_difference << 4) + (row_col_difference << 3)	+ address_1_TMVP;
						end
						if (address_2_isRow_TMVP) begin
							address_2			<=	(row_col_difference << 4) + (row_col_difference << 3)	- address_2_TMVP;
						end
						else begin
							address_2			<=	(row_col_difference << 4) + (row_col_difference << 3)	+ address_2_TMVP;
						end
						address_1_isRow			<=	1'b0;
						address_2_isRow			<=	1'b0;
					end
					else begin
						address_1				<=	address_1_TMVP;
						address_2				<=	address_2_TMVP;
						address_1_isRow			<=	address_1_isRow_TMVP;
						address_2_isRow			<=	address_2_isRow_TMVP;
					end
				end
				address_valid					<=	address_row_valid_TMVP;		
			end
			// VEC
			always @(posedge clk) begin
				address_vec_1					<=	(col_idx << 4) + (col_idx << 3) + address_vec_1_TMVP;
				address_vec_2					<=	(col_idx << 4) + (col_idx << 3) + address_vec_2_TMVP;
				address_vec_valid				<=	address_vec_valid_TMVP;
			end
		end
	endgenerate
	
    //____________________Address_Modification____________________
    
	//____________________Saving_Results____________________
	always @(posedge clk) begin
		if (state == IDLE) begin
			counter_result	<=	0;	
		end
		else begin
			if (m_axis_tvalid_TMVP) begin
				if (counter_result	==	(SIZE_TMVP-1)) begin
					counter_result	<=	0;
				end
				else begin
					counter_result	<=	counter_result + 1;
				end
			end
		end
	end
	always @(posedge clk) begin
		counter_result_D				<=	counter_result;
		counter_result_D2				<=	counter_result_D;
		counter_result_D3				<=	counter_result_D2;
		m_axis_tvalid_TMVP_D			<=	m_axis_tvalid_TMVP;
		m_axis_tvalid_TMVP_D2			<=	m_axis_tvalid_TMVP_D;
		m_axis_tvalid_TMVP_D3			<=	m_axis_tvalid_TMVP_D2;
		m_axis_tdata_TMVP_D				<=	m_axis_tdata_TMVP;
		m_axis_tdata_TMVP_D2			<=	m_axis_tdata_TMVP_D;
		m_axis_tdata_TMVP_D3			<=	m_axis_tdata_TMVP_D2;
		col_idx_D						<=	col_idx;
		col_idx_D2						<=	col_idx_D;
		col_idx_D3						<=	col_idx_D2;
	end
	always @(posedge clk) begin
		if (state	==	TMVP_FREE) begin
			ram_result_base_address		<=	row_idx * SIZE_TMVP;
		end
		ram_result_read_address			<=	ram_result_base_address		+	counter_result;
		ram_result_base_address_D		<=	ram_result_base_address;
		ram_result_base_address_D2		<=	ram_result_base_address_D;
		ram_result_base_address_D3		<=	ram_result_base_address_D2;
	end
	always @(posedge clk) begin
		if (col_idx_D3 == 0) begin
			previous_data				<=	0;
		end
		else begin
			previous_data				<=	ram_result_read_data;
		end
		ram_result_write_data			<=	previous_data	+	m_axis_tdata_TMVP_D3;
		ram_result_write_address		<=	ram_result_base_address_D3	+ 	counter_result_D3;
		ram_result_write_en				<=	m_axis_tvalid_TMVP_D3;
	end

	dual_port_ram_TMVP #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH($clog2(N)))	result_ram_inst
	(
    	.clk(clk),
    	// Port A
		.data_a(ram_result_write_data), 	// Data input for writing
		.addr_a(ram_result_write_address), 	// Access address
    	.we_a(ram_result_write_en),  		// Write enable for port A
		// Port B
    	.addr_b(ram_result_read_address), 	// Access address
    	.q_b(ram_result_read_data)  		// Data output for port B
	);
	//____________________Saving_Results____________________

	//____________________Reading_Results____________________
	always @(posedge clk) begin
		m_axis_tdata						<=	ram_result_read_data	+	m_axis_tdata_TMVP_D2;
		m_axis_tvalid						<=	m_axis_tvalid_TMVP_D2	&&	(col_idx_D3 == (N/SIZE_TMVP-1));
	end
	//____________________Reading_Results____________________
endmodule
