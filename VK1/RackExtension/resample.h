#define SAMPLES_PER_ZERO_CROSSING 512
#define NUMBER_OF_ZERO_CROSSINGS 8
#define H_SIZE SAMPLES_PER_ZERO_CROSSING*NUMBER_OF_ZERO_CROSSINGS
#define KAISER_BETA 2

class circular_buffer_t;

enum resample_type {
	in,
	down,
	up,
	out,
	number_of_types,
};

inline int quickFloor(float value) {
	if (value < 0) {
		return (int)value - 1;
	}
	else {
		return (int)value;
	}
}

inline int quickCeil(float value) {
	if (value < 0) {
		return (int)value;
	}
	else {
		return (int)value +  1;
	}
}

// kaiser
static unsigned int factorial(unsigned int x) {
	unsigned int accumulator;
	if (x <= 1) {
		return 1;
	}
	accumulator = x*factorial(x-1);
	return accumulator;
}

static float bessel(float x) {
	float y = 0;
	for (unsigned int k = 0; k < 20; k++) {
		y += pow(pow(x/2, (int)k)/factorial(k), 2);
	}
	return y;
}

static float kaiser(int n, int M, int beta) {
	// see sasp/Kaiser_Window.html
	return bessel(beta*(float)sqrt(1 - pow((float)n/((float)M/2), 2)))/bessel((float)beta);
}

static float sinc(float x) {
	if (x == 0) {
		return 1;
	}
	else {
		return (float)sin((float)PI*x)/((float)PI*x);
	}
}

class resample_t {
private:
	float h[H_SIZE];
	float i_float;
	void create_window(void);
public:
	resample_t(void);
	int ccrma(circular_buffer_t *input,  
		circular_buffer_t *output, 
		int in_size,
		int out_size,
		float rho, 
		int type,
		bool strict);
};

resample_t::resample_t(void) : i_float(0.0) {
	create_window();
}

void resample_t::create_window(void) {
	int h_size = SAMPLES_PER_ZERO_CROSSING*NUMBER_OF_ZERO_CROSSINGS;
	int M = 2*h_size;
	int j = 0;
	for (float i = 0; i < NUMBER_OF_ZERO_CROSSINGS; i += 1.0/SAMPLES_PER_ZERO_CROSSING) {
		h[j] = sinc(i)*kaiser(j, M, KAISER_BETA);
		j++;
	}
}

int resample_t::ccrma(circular_buffer_t *input,  
		  circular_buffer_t *output, 
		  int in_size,
		  int out_size,
		  float rho, 
		  int type,
		  bool strict) {
	// ccrma.stanford.edu/~jos/resample
	int h_size = SAMPLES_PER_ZERO_CROSSING*NUMBER_OF_ZERO_CROSSINGS;
	// rho compensation
	if ((in_size - i_float)*rho <= (out_size - 1) && strict == true) {
		WriteDebug("Need more samples! %f, %d\n", (in_size - 0.5 - i_float)*rho, out_size);
		rho = (out_size - (float)0.999)/(in_size - i_float);
	}
	else if ((i_float + out_size/rho - in_size) <= -2 && strict == true) {
		WriteDebug("Need less samples! %f\n", (i_float + out_size/rho - in_size));
		rho = out_size/((float)-1.999 - i_float + in_size);
	}
	// latency calculation
	int k_max = 0;
	if (type == down) { // down
		k_max = quickCeil((float)(h_size-1)/(rho*SAMPLES_PER_ZERO_CROSSING));
	}
	else { // up
		k_max = quickCeil((float)(h_size-1)/SAMPLES_PER_ZERO_CROSSING);
	}
	// process
	int j = 0;
	while (i_float < in_size && j < out_size) {
		int i_int = quickFloor(i_float);
		float P = i_float - i_int; // P is shifted right by nl + nn
		float Pp;
		// left side convolution
		float l_float;
		if (type == down) { // down
			Pp = rho*P;
			l_float = Pp*SAMPLES_PER_ZERO_CROSSING; // l and interp shifted so l is whole
		}
		else { // up
			l_float = P*SAMPLES_PER_ZERO_CROSSING;
		}
		double sum = 0.0;
		int k = 0;
		while (l_float < h_size-1) {
			#if BLAM_DEBUG
			if (l_float < 0) {
				WriteDebug("Error: Optimization of floor\n");
			}
			#endif
			int l_int = (int)l_float; // Always positive - floor(l_float);
			float eta = l_float - l_int;
			float diff = h[l_int+1] - h[l_int];
			#if BLAM_DEBUG
			if (l_int+1 > h_size-1) {
				WriteDebug("Bad h access: %d\n", l_int+1);
			}
			#endif
			sum += input->readSample(i_int-k-k_max)*(h[l_int] + eta*diff); // test index
			k++;
			if (type == down) { // down
				l_float += rho*SAMPLES_PER_ZERO_CROSSING;
			}
			else { // up
				l_float += SAMPLES_PER_ZERO_CROSSING;
			}
		}
		// right side convolution
		if (type == down) {
			Pp = rho - Pp; // P is shifted right by nl + nn
			l_float = Pp*SAMPLES_PER_ZERO_CROSSING; // l and interp shifted so l is whole
		}
		else { // up
			P = 1 - P;
			l_float = P*SAMPLES_PER_ZERO_CROSSING;
		}
		k = 0;
		while (l_float < h_size-1) {
			#if BLAM_DEBUG
			if (l_float < 0) {
				WriteDebug("Error: Optimization of floor\n");
			}
			#endif
			int l_int = (int)l_float; // Always positive - floor(l_float);
			float eta = l_float - l_int;
			float diff = h[l_int+1] - h[l_int];
			#if BLAM_DEBUG
			if (l_int+1 > h_size-1) {
				WriteDebug("Bad h access: %d\n", l_int+1);
			}
			#endif
			sum += input->readSample(i_int+1+k-k_max)*(h[l_int] + eta*diff); // test index
			k++;
			if (type == down) { // down
				l_float += rho*SAMPLES_PER_ZERO_CROSSING;
			}
			else { // up
				l_float += SAMPLES_PER_ZERO_CROSSING;
			}
		}
		if (type == down) { // down
			output->pushSample(sum*rho);
		}
		else { // up
			output->pushSample(sum);
		}
		i_float += 1/rho;
		j++;
	}
	i_float -= in_size;
	input->moveTail(in_size);
	return j;
}