function P = defaultParams()
%DEFAULTPARAMS  Assumptions for the illustrative neighbourhood store.
%   All money is in INR. These numbers are plausible, not measured: replace
%   them with your own store's data to turn the twin into a real model.

% --- Calendar -------------------------------------------------------------
P.nDays    = 90;                          % simulated days per run (one quarter)
P.startDow = 1;                           % day 1 is a Monday
P.hours    = 10:19;                       % open 10:00-20:00 (start of each hour)
P.dowNames = {'Mon','Tue','Wed','Thu','Fri','Sat','Sun'};

% --- Footfall -------------------------------------------------------------
P.baseArrivals = 14;                      % customers per hour in an "average" hour
shape          = [0.45 0.65 0.95 1.05 0.70 0.60 0.85 1.25 1.40 1.00];
P.hourProfile  = shape / mean(shape);     % lunch rush and evening rush
P.dowFactor    = [0.85 0.85 0.90 0.95 1.15 1.45 1.35];   % Mon..Sun
P.dayNoiseSigma = 0.12;                   % day-to-day demand shock (lognormal)
P.trafficLift  = 0.8;                     % extra footfall per unit of discount

% --- Checkout and staffing --------------------------------------------------
P.serviceRate = 9;                        % customers one person serves per hour
P.balkRate    = 0.35;                     % share of the waiting queue that leaves each hour
P.staffBase   = 2 * ones(1, numel(P.hours));   % people on duty in each hour
P.wagePerHour = 100;                      % INR per person-hour
P.rentPerDay  = 4000;                     % INR per day (rent, power, other fixed costs)

% --- Products ---------------------------------------------------------------
P.cat        = {'Essentials','Snacks','Premium'};
P.price      = [120  60  450];            % INR per unit
P.unitCost   = [ 85  38  300];            % INR per unit
P.attach     = [0.9 1.4 0.35];            % units bought per served customer
P.elasticity = [0.6 1.8 1.4];             % price elasticity of demand

% --- Inventory policy (reorder-point system) --------------------------------
P.stock0       = [400 700 120];           % opening stock, units
P.reorderPoint = [250 450  70];           % order when stock + on-order <= this
P.orderQty     = [500 800 150];           % units per order
P.leadTime     = 2;                       % days from order to delivery
P.holdCost     = [0.15 0.08 0.60];        % INR per unit per day
P.orderCost    = 250;                     % INR fixed cost per order placed
end
