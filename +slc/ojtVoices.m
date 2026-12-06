function [ids, labels] = ojtVoices()
% OJTVOICES  pyopenjtalk の声の一覧 (設定のドロップダウン用)。どちらも CC BY 3.0
%
%   [ids, labels] = slc.ojtVoices()     % ids = ["mei", "m001"]

ids = ["mei", "m001"];
labels = [slc.tr("Mei (女性。pyopenjtalk に同梱)"), slc.tr("M001 (男性。HTS Voice「NIT ATR503 M001」を入れる)")];
end
